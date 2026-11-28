# T13 — Đặc tả Backend: Quay lại App sau khi thanh toán PayOS

## 1. Bối cảnh hiện tại
Hiện tại `BillingServiceImpl.createPaymentLink` ở `more-job-be` luôn tạo `returnUrl` và `cancelUrl` cho PayOS theo dạng web:

```text
<frontendUrl>/payment/result?orderId=<id>
```

Vì vậy khi người dùng mở trang thanh toán PayOS từ ứng dụng Flutter (`more-job-fem`), sau khi thanh toán xong hoặc hủy giao dịch, PayOS điều hướng về trình duyệt web thay vì quay lại app.

App đã sẵn sàng:
- Khai báo deep link `morejob://payment/result?orderId=<id>` trên Android (`AndroidManifest.xml`) và iOS (`Info.plist`), xử lý qua `app_links`.
- Có màn hình `PaymentResultPage` poll `GET /billing/orders/{orderId}` (mỗi 3 giây, tối đa 60 giây) và hiển thị kết quả.
- Có cơ chế dự phòng kiểm tra trạng thái đơn hàng 1 lần khi app resume (phục vụ giai đoạn PayOS vẫn trả về web).

## 2. Thay đổi cần làm ở Backend (`more-job-be`)

### 2.1. Nhận cờ `client` trên `POST /billing/checkout-sessions`
- Mở rộng request body của `POST /billing/checkout-sessions` nhận thêm trường tùy chọn `client` (enum/whitelist: `"web"` | `"app"`, mặc định `"web"` để giữ tương thích ngược hoàn toàn với web frontend).
  - Ví dụ từ mobile app:
    ```json
    {
      "planCode": "STUDENT_AI_PRO",
      "client": "app"
    }
    ```
  - Nếu `client` không truyền hoặc khác `"app"`, backend giữ nguyên hành vi hiện tại (`<frontendUrl>/payment/result?orderId=<id>`).

### 2.2. Dùng App Return URL cấu hình trên server (tránh Open Redirect)
- **Không** nhận `returnUrl` hoặc `cancelUrl` tùy ý từ client gửi lên để tránh lỗ hổng **Open Redirect** (kẻ tấn công truyền URL giả mạo để đánh lừa người dùng sau khi rời cổng thanh toán).
- Cấu hình URL trả về cho mobile ngay trên server (ví dụ trong `application.yml` / biến môi trường):
  ```yaml
  app:
    billing:
      app-return-url: morejob://payment/result
  ```
- Trong `BillingServiceImpl.createPaymentLink`:
  - Khi `client == "app"`, tạo cả `returnUrl` và `cancelUrl` bằng cấu hình server:
    ```text
    morejob://payment/result?orderId=<orderId>
    ```
  - Lưu ý kiểm tra PayOS chấp nhận custom scheme (`morejob://...`) trên môi trường thực tế; nếu PayOS yêu cầu `https://`, có thể dùng trang cầu nối trên chính `<frontendUrl>` (App Links / Universal Links hoặc trang trung gian gọi `morejob://payment/result?orderId=<orderId>`) với domain cố định do server quản lý.

## 3. Thay đổi phía App sau khi Backend hỗ trợ
- Chỉ cần bổ sung `'client': 'app'` vào body của `POST /billing/checkout-sessions` trong `lib/billing_pages.dart` (`_startCheckout`).
- Toàn bộ xử lý deep link `morejob://payment/result?orderId=<id>` và `PaymentResultPage` đã sẵn sàng nhận kết quả.
