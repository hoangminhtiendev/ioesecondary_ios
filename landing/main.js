// Nội dung từng lớp (số liệu lấy từ manifest của app)
const GRADES = {
  1: {
    img: "assets/grade1.webp",
    desc: "Làm quen tiếng Anh qua hình ảnh và âm thanh: từ vựng, chọn hình, ghép câu đơn giản.",
    facts: ["Hơn 7.000 câu hỏi", "3 vòng thi: Cấp trường, Cấp xã/phường, Cấp tỉnh", "Mỗi bài thi 100 câu – 30 phút"],
    ios: "ok", android: "soon",
  },
  2: {
    img: "assets/grade2.webp",
    desc: "Nâng dần độ khó: câu hỏi nhiều chủ đề hơn, rèn phản xạ nghe – nhìn – chọn đáp án.",
    facts: ["Hơn 6.000 câu hỏi", "3 vòng thi: Cấp trường, Cấp xã/phường, Cấp tỉnh", "Mỗi bài thi 100 câu – 30 phút"],
    ios: "ok", android: "soon",
  },
  3: {
    img: "assets/grade3-result.webp",
    desc: "Lộ trình đầy đủ nhất, đủ cả 4 vòng IOE. Có điểm cao nhất, điểm lần gần nhất và số lần thi mỗi ngày.",
    facts: ["Hơn 10.000 câu hỏi", "4 vòng thi: Cấp trường, xã/phường, tỉnh, quốc gia", "Mỗi bài thi 200 câu – 30 phút"],
    ios: "ok", android: "ok",
  },
  4: {
    img: "assets/grade-picker.webp",
    desc: "Bộ câu hỏi soạn riêng cho Lớp 4, đủ 4 vòng thi, nhiều chủ đề hơn để con lên trình.",
    facts: ["Hơn 15.000 câu hỏi", "4 vòng thi: Cấp trường, xã/phường, tỉnh, quốc gia", "Mỗi bài thi 200 câu – 30 phút"],
    ios: "ok", android: "soon",
  },
  5: {
    img: "assets/grade-picker.webp",
    desc: "Bộ câu hỏi soạn riêng cho Lớp 5, đủ 4 vòng thi, giúp con tự tin bước vào các vòng thi cao nhất.",
    facts: ["Hơn 15.000 câu hỏi", "4 vòng thi: Cấp trường, xã/phường, tỉnh, quốc gia", "Mỗi bài thi 200 câu – 30 phút"],
    ios: "ok", android: "soon",
  },
};

const $ = (s) => document.querySelector(s);
const badge = (state, name) =>
  `<span class="badge ${state}">${state === "ok" ? "✅" : "⏳"} ${name}: ${state === "ok" ? "Đã có" : "Sắp ra mắt"}</span>`;

function showGrade(g) {
  const d = GRADES[g];
  $("#gTitle").textContent = `Lớp ${g}`;
  $("#gDesc").textContent = d.desc;
  $("#gFacts").innerHTML = d.facts.map((f) => `<li>${f}</li>`).join("");
  $("#gAvail").innerHTML = badge(d.ios, "iPhone/iPad") + badge(d.android, "Android");
  $("#gImg").src = d.img;
  document.querySelectorAll(".tab").forEach((t) => {
    const on = t.dataset.g === String(g);
    t.classList.toggle("active", on);
    t.setAttribute("aria-selected", on);
  });
}
document.querySelectorAll(".tab").forEach((t) => t.addEventListener("click", () => showGrade(t.dataset.g)));
showGrade(3);

// Hiện hiệu ứng khi cuộn
const io = new IntersectionObserver(
  (es) => es.forEach((e) => e.isIntersecting && (e.target.classList.add("in"), io.unobserve(e.target))),
  { threshold: 0.12 }
);
document.querySelectorAll(".card,.step,.plan,.shot,.grade-panel,details").forEach((el) => {
  el.classList.add("rv");
  io.observe(el);
});

// Thanh tải app cố định trên điện thoại: hiện sau khi cuộn qua hero, trỏ tới store phù hợp
const sticky = $("#sticky");
const isAndroid = /android/i.test(navigator.userAgent);
if (isAndroid) {
  $("#stickyBtn").href = "https://play.google.com/store/apps/details?id=com.tien.ioelop3_android";
}
const onScroll = () => sticky.classList.toggle("show", scrollY > 520);
addEventListener("scroll", onScroll, { passive: true });
onScroll();
$("#year").textContent = new Date().getFullYear();
