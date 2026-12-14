# Landing page – Luyện Thi IOE Tiểu Học

Trang tĩnh thuần HTML/CSS/JS, không cần build.

## Deploy GitHub → Netlify
1. Đưa thư mục `landing/` lên một repo GitHub (hoặc cả repo, rồi đặt *Base directory* = `landing`).
2. Netlify → Add new site → Import from Git → chọn repo. Build command để trống, Publish directory = `.` (đã khai báo trong `netlify.toml`).
3. Sau khi có tên miền, đổi `og:image` trong `index.html` thành URL tuyệt đối, ví dụ `https://luyenthiioetieuhoc.netlify.app/assets/og.jpg` (đã làm) (Facebook/Zalo cần URL đầy đủ để hiện ảnh chia sẻ).

## Cập nhật khi ra bản mới
- Link store: tìm `apps.apple.com` / `play.google.com` trong `index.html` (và `main.js` cho thanh tải app trên Android).
- Thông tin từng lớp (số câu, trạng thái iOS/Android): đối tượng `GRADES` đầu `main.js`.
  Khi Android có thêm lớp hoặc Android có thêm lớp, đổi `"soon"` thành `"ok"`, và sửa câu trả lời trong mục FAQ.
- Ảnh chụp: thay file trong `assets/` (webp, rộng 1400px).
