# Phân Tích Thị Trường & Định Giá Ô Tô Cũ Tại Đức (Python • PostgreSQL • Power BI)

## 1. Tổng Quan Dự Án
Dự án phân tích dữ liệu toàn trình (end-to-end) trên **371.403** tin đăng ô tô cũ tại Đức (nguồn eBay Kleinanzeigen) nhằm khám phá các yếu tố tác động đến giá, đường cong khấu hao, phân bổ nguồn cung theo khu vực, tốc độ thanh khoản và xây dựng công cụ lọc **"Xe cọp – Giá hời"** cho đội ngũ thu mua.

- **Công cụ sử dụng:** Python (`pandas`, `numpy`, `sqlalchemy`), PostgreSQL (`pgAdmin 4`), Power BI Desktop (DAX, Custom JSON Theme).
- **Dữ liệu sau làm sạch:** **285.243** bản ghi hợp lệ (tỷ lệ giữ lại **76,8%**; loại bỏ 86.160 bản ghi trùng lặp, sai năm đăng ký/giá bán và ngoại lai cực đoan).

---

## 2. Cấu Trúc Thư Mục
```text
Used-Car-Market-Analytics/
├── notebooks/
│   └── 01_eda_and_cleaning.ipynb        # Làm sạch dữ liệu, tạo biến đặc trưng, lọc xe hời & đẩy vào PostgreSQL
├── sql/
│   └── 02_market_pricing_analysis.sql   # 10 truy vấn SQL phân tích nghiệp vụ (CTEs, Window Functions, PERCENTILE_CONT)
├── dashboard/
│   ├── auto_theme.json                  # File giao diện Power BI tùy chỉnh ("German Auto Cockpit")
│   ├── used_cars_dashboard.pbix         # Dashboard tương tác 3 trang trên Power BI
│   ├── 1_overview.png
│   ├── 2_pricing.png
│   └── 3_bargains.png
├── report/
│   └── used_cars_dashboard.pdf          # Báo cáo xuất định dạng PDF
├── .gitignore
└── README.md
```

---

## 3. Các Phát Hiện Chính (Key Insights)

### Bức Tranh Thị Trường & Mức Độ Tập Trung Thương Hiệu
- **Phân phối giá lệch phải:** Giá trung bình toàn thị trường là **€6.519**, trong khi giá trung vị là **€3.800** (kéo lên bởi các dòng xe sang và đời mới). Số km đã đi trung bình (ODO) đạt **125.123 km**, thời gian đăng bán trung bình **9,1 ngày** (trung vị **6 ngày**).
- **Top 5 hãng chiếm lĩnh nguồn cung:** 5 thương hiệu dẫn đầu chiếm **62,8%** tổng lượng tin đăng (179.168 xe), gồm: **Volkswagen** (60.563 xe; 21,2%; trung vị €3.650), **BMW** (33.909 xe; €6.499), **Mercedes-Benz** (28.524 xe; €5.600), **Opel** (28.480 xe; €2.049,5) và **Audi** (27.692 xe; €6.899,5).
- **Phân bổ theo khu vực (PLZ2):** Nguồn cung tập trung lớn nhất tại **PLZ 45** (Essen/vùng Ruhr — 6.562 xe, giá trung vị €3.400) và **PLZ 65** (Wiesbaden/Frankfurt — 5.952 xe, mặt bằng giá cao hơn với trung vị €4.200).

### Các Yếu Tố Tác Động Mạnh Đến Giá Xe
- **Tác động của hỏng hóc chưa sửa:** Xe có hỏng hóc chưa sửa (`ja`, 22.514 xe) có giá trung vị chỉ **€1.500** so với **€4.500** của xe nguyên vẹn (`nein`, 227.016 xe) — sụt giá tới **-66,7% (-€3.000)** theo trung vị (-61,0% theo giá trung bình).
- **Chênh lệch hộp số (kiểm soát cùng đời 2010):** Xe số tự động (`automatik`, trung vị **€16.800**) có giá cao hơn **+80,6% (+€7.500)** so với xe số sàn (`manuell`, **€9.300**), phản ánh cả nhu cầu hộp số tự động lẫn việc các bản số tự động thường đi kèm cấu hình cao cấp hơn.
- **Khấu hao theo mốc ODO:** Nhóm xe chạy **150k+ km** chiếm tới **63,0%** nguồn cung (179.775 xe). Giá trung vị giảm đều và rất mạnh qua từng ngưỡng ODO: `<= 50k km` (€12.500) → `50k–100k km` (€7.490, **-40,1%**) → `100k–149k km` (€4.500, **-39,9%**) → `150k+ km` (€2.600, **-42,2%**).
- **Công suất động cơ:** Mã lực (`power_ps`) có mối tương quan thuận từ trung bình đến mạnh với giá bán (**Hệ số tương quan Pearson r = 0,593**).

### Thanh Khoản & Lọc "Xe Cọp – Giá Hời" Thực Tế
- **Top dòng xe bán nhanh nhất (`n >= 1.000`):** Các dòng xe phổ thông, thực dụng có tốc độ luân chuyển nhanh nhất — **Opel Zafira** (7,59 ngày), **Opel Corsa** (8,09 ngày), **Ford Ka** (8,19 ngày), **Renault Scenic** (8,22 ngày) và **VW Passat** (8,26 ngày).
- **Tinh chỉnh chất lượng dữ liệu khi săn deal:** Bộ lọc ban đầu (`year >= 2003`, `ODO < 150k`, `notRepairedDamage = nein`, `price < P25` của từng dòng xe) cho ra **2.661** tin đăng. Kiểm tra sâu các tin giảm giá sâu nhất phát hiện **203 tin nhiễu** (nhóm dòng xe gom chung `andere` và các tin đăng giá ~€500 cho BMW/Audi Q5 đời 2014–2015 nghi là giá trả góp/tiền cọc). Sau khi loại `andere`/`unknown` và áp ngưỡng sàn giá `>= 35%` trung vị dòng xe, hệ thống lọc được **2.458 deal thực tế** với giá trung bình **~€6.940**, rẻ hơn trung vị thị trường trung bình **35,0%**.

---

## 4. Dashboard Tương Tác Power BI ("German Auto Cockpit")

### Trang 1: Tổng Quan Thị Trường & Phân Bổ Khu Vực
![Tổng quan thị trường](dashboard/1_overview.png)

### Trang 2: Các Yếu Tố Định Giá & Khấu Hao
![Yếu tố định giá](dashboard/2_pricing.png)

### Trang 3: Thanh Khoản & Công Cụ Săn Xe Hời
![Săn xe hời](dashboard/3_bargains.png)

---

## 5. Hướng Dẫn Chạy Lại Dự Án
1. Tải bộ dữ liệu [Used Cars Database (eBay Kleinanzeigen)](https://www.kaggle.com/datasets/orgesleka/used-cars-database) và đặt file `autos.csv` vào thư mục `data/`.
2. Chạy `notebooks/01_eda_and_cleaning.ipynb` (cập nhật `PG_PASSWORD` theo mật khẩu PostgreSQL trên máy bạn) để làm sạch dữ liệu và nạp vào bảng `used_cars_db.used_cars_clean`.
3. Mở và chạy `sql/02_market_pricing_analysis.sql` trong pgAdmin 4 để tái lập toàn bộ 10 truy vấn phân tích.
4. Mở `dashboard/used_cars_dashboard.pbix` bằng Power BI Desktop và cập nhật đường dẫn dữ liệu nếu cần.
