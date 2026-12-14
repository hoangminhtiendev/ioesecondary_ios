//
//  NetworkMonitor.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Network Monitor
//

import Foundation
import Network
import SwiftUI

/// ✅ Network connectivity monitor using Apple's Network framework
@MainActor
final class NetworkMonitor: ObservableObject {
    // Singleton instance
    static let shared = NetworkMonitor()
    
    // Published properties for SwiftUI
    @Published var isConnected: Bool = true
    @Published var connectionType: ConnectionType = .unknown
    @Published var showNoInternetAlert: Bool = false
    
    // Network path monitor
    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "NetworkMonitor")
    
    // Connection types
    enum ConnectionType: String {
        case wifi = "WiFi"
        case cellular = "Sóng điện thoại"
        case ethernet = "Ethernet"
        case unknown = "Unknown"
        case none = "No Connection"
    }
    
    private init() {
        startMonitoring()
    }
    
    /// Start monitoring network connectivity
    func startMonitoring() {
        monitor.pathUpdateHandler = { [weak self] path in
            guard let self = self else { return }
            
            Task { @MainActor in
                // Update connection status
                let wasConnected = self.isConnected
                self.isConnected = path.status == .satisfied
                
                // Update connection type
                if path.usesInterfaceType(.wifi) {
                    self.connectionType = .wifi
                } else if path.usesInterfaceType(.cellular) {
                    self.connectionType = .cellular
                } else if path.usesInterfaceType(.wiredEthernet) {
                    self.connectionType = .ethernet
                } else if path.status == .satisfied {
                    self.connectionType = .unknown
                } else {
                    self.connectionType = .none
                }
                
                // Show alert if connection lost
                if wasConnected && !self.isConnected {
                    self.showNoInternetAlert = true
                    print("❌ Internet connection lost")
                } else if !wasConnected && self.isConnected {
                    print("✅ Internet connection restored (\(self.connectionType.rawValue))")
                }
                
                // Log status
                print("🌐 Network status: \(self.isConnected ? "Connected" : "Disconnected") via \(self.connectionType.rawValue)")
            }
        }
        
        monitor.start(queue: queue)
        print("🔍 Network monitoring started")
    }
    
    /// Stop monitoring (call when app terminates)
    func stopMonitoring() {
        monitor.cancel()
        print("🛑 Network monitoring stopped")
    }
    
    /// Check if connected to WiFi
    var isConnectedViaWiFi: Bool {
        connectionType == .wifi
    }
    
    /// Check if connected to cellular
    var isConnectedViaCellular: Bool {
        connectionType == .cellular
    }
    
    /// Get connection status string
    var connectionStatusText: String {
        if isConnected {
            return "Kết nối Internet bằng \(connectionType.rawValue)"
        } else {
            return "Không có kết nối Internet"
        }
    }
    
    /// Get connection emoji
    var connectionEmoji: String {
        switch connectionType {
        case .wifi: return "📶"
        case .cellular: return "📱"
        case .ethernet: return "🔌"
        case .unknown: return "🌐"
        case .none: return "❌"
        }
    }
}

// MARK: - SwiftUI View Modifier for No Internet Alert
struct NoInternetAlert: ViewModifier {
    @ObservedObject var networkMonitor = NetworkMonitor.shared
    @State private var hasShownAlert = false
    
    func body(content: Content) -> some View {
        content
            .alert("Không có kết nối Internet", isPresented: $networkMonitor.showNoInternetAlert) {
                Button("OK") {
                    networkMonitor.showNoInternetAlert = false
                }
                Button("Cài đặt") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
            } message: {
                Text("Ứng dụng này cần Internet để tải nội dung. Vui lòng kiểm tra lại kết nối Internet và thử lại.")
            }
            .onChange(of: networkMonitor.isConnected) { isConnected in
                if !isConnected && !hasShownAlert {
                    networkMonitor.showNoInternetAlert = true
                    hasShownAlert = true
                } else if isConnected {
                    hasShownAlert = false
                }
            }
    }
}

extension View {
    /// Apply no internet monitoring and alert to any view
    func monitorNetwork() -> some View {
        modifier(NoInternetAlert())
    }
}

// MARK: - Network Status Banner View
struct NetworkStatusBanner: View {
    @ObservedObject var networkMonitor = NetworkMonitor.shared
    @State private var isVisible = false
    
    var body: some View {
        VStack {
            if !networkMonitor.isConnected {
                HStack(spacing: 12) {
                    Image(systemName: "wifi.slash")
                        .font(.title2)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Không có kết nối Internet")
                            .font(.headline)
                        Text("Ứng dụng cần Internet để hoạt động")
                            .font(.caption)
                    }
                    
                    Spacer()
                    
                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        Text("Cài đặt")
                            .font(.caption)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.white.opacity(0.3))
                            .cornerRadius(8)
                    }
                }
                .foregroundColor(.white)
                .padding()
                .background(
                    LinearGradient(
                        colors: [Color.red, Color.orange],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .cornerRadius(12)
                .shadow(radius: 5)
                .padding()
                .transition(.move(edge: .top).combined(with: .opacity))
                .animation(.spring(), value: isVisible)
                .onAppear {
                    isVisible = true
                }
            }
            
            Spacer()
        }
        .allowsHitTesting(!networkMonitor.isConnected)
    }
}

// MARK: - Connection Status Indicator (Small Badge)
struct ConnectionStatusBadge: View {
    @ObservedObject var networkMonitor = NetworkMonitor.shared
    
    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(networkMonitor.isConnected ? Color.green : Color.red)
                .frame(width: 8, height: 8)
            
            Text(networkMonitor.connectionType.rawValue)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.gray.opacity(0.1))
        .cornerRadius(8)
    }
}

// MARK: - No Internet Full Screen View
struct NoInternetView: View {
    let retryAction: () -> Void
    
    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "wifi.slash")
                .font(.system(size: 80))
                .foregroundColor(.red)
            
            Text("Không có kết nối Internet")
                .font(.title)
                .fontWeight(.bold)
            
            Text("Ứng dụng cần sử dụng Internet để tải hình ảnh, âm thanh và nội dung.")
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
                .padding(.horizontal, 40)
            
            VStack(spacing: 12) {
                Button {
                    retryAction()
                } label: {
                    HStack {
                        Image(systemName: "arrow.clockwise")
                        Text("Thử lại")
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .cornerRadius(12)
                }
                
                Button {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                } label: {
                    HStack {
                        Image(systemName: "gear")
                        Text("Cài đặt")
                    }
                    .font(.headline)
                    .foregroundColor(.blue)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(12)
                }
            }
            .padding(.horizontal, 40)
        }
        .padding()
    }
}
