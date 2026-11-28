# T6 – Spec phỏng vấn AI bằng giọng nói và camera (native)

Trạng thái: chờ Duc duyệt · Người viết: Claude · Ngày: 29/11/2026
Áp dụng cho: T7 (logic) và T8 (UI phòng phỏng vấn), session Antigravity `fem-ai-interview`.

## 1. Mục tiêu và phạm vi

App làm được như web `/users/ai-interview`: ứng viên chọn vị trí, đồng ý xử lý dữ liệu, rồi phỏng vấn bằng giọng nói với AI, có preview camera. Sau buổi phỏng vấn xem được báo cáo và lịch sử. Chế độ trả lời bằng chữ hiện có vẫn được giữ làm dự phòng.

Ngoài phạm vi: không sửa BE, không lưu audio/video, không gửi hình camera đi đâu cả.

## 2. Hai provider của BE

`POST /api/v1/ai-interviews` trả về `AiInterviewStartResponse(sessionId, clientSecret, tokenExpiresAt, position, expiresAt, provider, firstQuestion)`. App phải làm được cả hai nhánh, giống `use-live-interview.ts`.

| provider | Cách hội thoại | Web làm ở | App làm bằng |
|---|---|---|---|
| `openai` | WebRTC thẳng tới OpenAI Realtime bằng `clientSecret` ngắn hạn. Chỉ gửi audio; sự kiện đi qua data channel `oai-events` | `utils/realtime-connection.ts`, `utils/realtime-events.ts` | `flutter_webrtc` |
| `deepseek` | Hỏi đáp dạng chữ qua `POST /{id}/answer`; câu hỏi đọc bằng TTS, câu trả lời nhận bằng STT trên máy | `utils/deepseek-connection.ts`, `utils/vietnamese-voice.ts` | `flutter_tts` + `speech_to_text` |

`clientSecret` chỉ giữ trong bộ nhớ, không log, không lưu xuống máy.

## 3. Luồng

1. **Thiết lập:** nhập vị trí (hoặc lấy từ tin tuyển dụng `sourcedJobId`) và mô tả công việc nếu có. Bắt buộc tick đồng ý; BE từ chối nếu `consent` khác `true`.
2. **Xin quyền:** quyền micro bắt buộc, camera không bắt buộc. Từ chối micro thì đề nghị chuyển sang chế độ chữ.
3. **Bắt đầu:** gọi `POST /ai-interviews` với body `{position, jobDescription?, sourcedJobId?, consent: true}`. Hết lượt thì BE báo lỗi gói, app dẫn sang trang gói (đã có `BillingPricingPage`).
4. **Kết nối:**
   - `openai`: tạo `RTCPeerConnection`, thêm audio track của micro, tạo data channel `oai-events`. Gửi SDP offer tới `https://api.openai.com/v1/realtime/calls` với `Authorization: Bearer <clientSecret>`, `Content-Type: application/sdp`, rồi đặt answer. Data channel mở thì gửi `{"type":"response.create"}`. Quá 30 giây chưa kết nối thì báo lỗi, giống web.
   - `deepseek`: hiện và đọc `firstQuestion` bằng TTS giọng `vi-VN`. Máy không có giọng tiếng Việt thì chỉ hiện chữ kèm thông báo; không đọc bằng giọng ngôn ngữ khác. Ứng viên bấm giữ để nói (STT `vi_VN`), xem lại chữ, rồi gửi `POST /{id}/answer {requestId, text}`. `requestId` giữ nguyên khi gửi lại cùng một câu để BE xử lý idempotent.
5. **Trong phòng:**
   - Trạng thái: đang kết nối, AI đang nói, đang nghe bạn, đang xử lý, mất kết nối.
   - Nút: tắt/bật mic, tắt/bật camera, kết thúc.
   - Đồng hồ đếm tới `expiresAt`; hết giờ thì tự kết thúc.
6. **Transcript:**
   - `openai`: dựng lượt hội thoại từ sự kiện realtime như class `InterviewTranscript` trong `realtime-events.ts`. Lượt của ứng viên đến từ `conversation.item.input_audio_transcription.*`, lượt của AI từ `response.output_audio_transcript.*`. Tối đa 200 lượt, mỗi lượt tối đa 8000 ký tự.
   - Lưu dần qua `POST /{id}/transcript {turns:[{providerItemId, speaker, sequence, text}]}`, mỗi lần tối đa 20 lượt, chỉ gửi lượt chưa lưu (giống `TranscriptSaver`). `providerItemId` phải khớp `[A-Za-z0-9_-]{1,128}`.
7. **Kết thúc:** `POST /{id}/end {turns:[3 lượt cuối chưa lưu]}`, đóng WebRTC/TTS/STT, tắt camera, rồi `POST /{id}/report`. Báo cáo lỗi thì có nút thử lại.
8. **Báo cáo và lịch sử:** `GET /{id}`, `GET /{id}/report`, `GET /ai-interviews?page&size`. Hiển thị theo `interview-report.tsx`.

## 4. Gói Flutter đề xuất

| Gói | Dùng cho | Ghi chú |
|---|---|---|
| `flutter_webrtc` | provider openai | Có sẵn audio processing (echo cancel, noise suppress) |
| `speech_to_text` | provider deepseek | Locale `vi_VN`; thiếu thì báo và cho gõ chữ |
| `flutter_tts` | provider deepseek | Chọn giọng `vi-VN`; không có thì không đọc |
| `camera` | preview camera trước | Chỉ preview, không ghi, không gửi |
| `permission_handler` | đã có (12.0.1) | Mic, camera |
| `wakelock_plus` | giữ màn hình sáng trong buổi | Không bắt buộc |

## 5. Quyền và cấu hình nền tảng

- **Android:** `RECORD_AUDIO`, `CAMERA`, `MODIFY_AUDIO_SETTINGS` (WebRTC), `INTERNET`. Kiểm tra `minSdk` theo yêu cầu của `flutter_webrtc`.
- **iOS:** `NSMicrophoneUsageDescription`, `NSCameraUsageDescription`, `NSSpeechRecognitionUsageDescription`, viết bằng tiếng Việt. Cần thêm background mode `audio` nếu muốn giữ phiên khi khóa màn hình (đề xuất: không giữ, kết thúc phiên).

## 6. Mất mạng và vòng đời app

| Tình huống | Xử lý |
|---|---|
| WebRTC chuyển `disconnected` | Chờ 5 giây; không hồi phục thì báo mất kết nối, lưu transcript, cho phép kết thúc và chấm điểm |
| Gọi `/transcript` lỗi | Giữ lượt trong hàng đợi trên bộ nhớ, thử lại khi gọi lần sau hoặc khi kết thúc; không chặn hội thoại |
| `/answer` timeout (75 giây như web) | Giữ nguyên `requestId`, cho bấm gửi lại |
| App vào nền | Tắt camera và micro, gọi `/end` với các lượt cuối (giống `abandonInterview` của web), chuyển sang màn báo cáo khi quay lại |
| Hết hạn access token giữa buổi | API của app tự refresh (đã có); kết nối WebRTC dùng `clientSecret` nên không bị ảnh hưởng |
| Bị gọi điện đến | Xử lý như vào nền |

## 7. Cấu trúc code đề xuất

- `lib/ai_interview/ai_interview_api.dart`: gọi API, có kiểu cho các DTO.
- `lib/ai_interview/realtime_connection.dart`: WebRTC + parser sự kiện + bộ cộng transcript; transport tiêm vào được để test.
- `lib/ai_interview/deepseek_connection.dart`: TTS/STT + `/answer`; TTS/STT tiêm vào được.
- `lib/ai_interview/transcript_saver.dart`: port `TranscriptSaver`.
- `lib/ai_interview/interview_controller.dart`: máy trạng thái phiên (setup → connecting → active → ending → reporting → report | error).
- `lib/ai_interview/views/`: `setup_view.dart`, `room_view.dart` (T8, theo `layers/Phong van.png`, avatar `hr-interviewer-cartoon.png` lấy từ web), `report_view.dart`, `history_view.dart`.
- `lib/ai_interview.dart` giữ `AiInterviewPage` làm cửa vào để không đổi API công khai.

## 8. Test bắt buộc

- Parser sự kiện realtime và bộ cộng transcript: cùng bộ ca với `realtime-events.test.ts`.
- `TranscriptSaver`: chia lô 20, không gửi trùng, thử lại sau lỗi.
- Controller: chuyển trạng thái đúng với transport giả; hết giờ thì tự kết thúc; vào nền thì gọi `/end`.
- Deepseek: không có giọng `vi-VN` thì không đọc và hiện thông báo; `requestId` giữ nguyên khi gửi lại.
- Widget: phòng phỏng vấn ở từng trạng thái (đang nghe, đang nói, tắt mic, tắt camera, mất kết nối).
- Nghiệm thu tay (T14): một buổi trọn vẹn trên emulator Android có micro, với cả hai provider nếu BE bật được.

## 9. Có nên khôi phục bản `ai_interview.dart` 950 dòng không

**Đề xuất: không khôi phục làm nền.** Chỉ tham khảo bố cục 4 tab (Thiết lập, Phòng phỏng vấn, Báo cáo, Lịch sử) cho T8. Lý do, tôi đã đối chiếu bản ở commit `f74610c`:

- Gọi API sai hợp đồng với BE: `/answer` gửi `{answer, content}`, trong khi BE yêu cầu `{requestId, text}`; `/transcript` gửi `{speaker, content}`, trong khi BE yêu cầu `{turns:[...]}`; `/end` không gửi body.
- Body bắt đầu phiên gửi `positionTitle, targetRole, language, difficulty, consentGiven`, nhưng BE chỉ nhận `position, jobDescription, sourcedJobId, consent`. `consent` sẽ thiếu nên BE từ chối.
- Khi BE lỗi, bản cũ tự sinh phiên giả `local-...` với câu hỏi soạn sẵn, cho người dùng tưởng đang phỏng vấn thật. Điều này trái với yêu cầu trung thực của tính năng.
- Không có giọng nói, camera, transcript theo lượt hay xử lý hết giờ.

Bản thu gọn hiện tại gọi đúng API (`position`, `consent`, `requestId/text`, `/end {turns}`) nên dùng làm phần dữ liệu và chế độ chữ dự phòng. T7/T8 dựng lại UI theo mục 7.

## 10. Câu hỏi cho Duc

1. BE production đang chạy provider nào (`openai` hay `deepseek`)? Nếu chỉ một provider thì T7 làm provider đó trước.
2. Có cần giữ phiên khi khóa màn hình không? Đề xuất: không.
3. Có cần ghi hình hoặc ghi âm không? Đề xuất: không, giữ nguyên chính sách như web.
