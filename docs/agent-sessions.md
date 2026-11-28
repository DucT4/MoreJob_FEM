# Agent CLI sessions

Mỗi tính năng dùng một session CLI chung. Lần gọi đầu tạo session, các lần sau (kể cả sửa lỗi sau review) resume đúng ID này.

| Session | Tác vụ | Công cụ | ID | Nhánh |
|---|---|---|---|---|
| fem-build | T2 | Antigravity | 238629a9-0f38-4bc8-a83f-e1f1b08d9695 | chore/fem-build-apk |
| fem-numerology | T5 | Antigravity | 6404021e-64ef-42c0-b39c-f5b5b588c1fa | feat/fem-numerology |
| fem-webview-sso | T3, T4, T12 | Antigravity | 8c4e6500-a3b5-4b67-b5cd-3448605a3479 | feat/fem-webview-sso |

Resume: `agy -p "<prompt>" --conversation <ID> --mode accept-edits --output-format json`

## Build APK sau proxy Avast (T2)

Không sửa cacerts của JDK. Chỉ đặt biến môi trường trong cửa sổ PowerShell build:

```powershell
$ts='-Djavax.net.ssl.trustStore=D:\project\more-job\more-job-be\tmp\fem-completion\build-cacerts -Djavax.net.ssl.trustStorePassword=changeit'
$env:GRADLE_OPTS=$ts; $env:JAVA_TOOL_OPTIONS=$ts
flutter build apk --debug
```

Antigravity chạy headless cần allowlist lệnh theo phiên (`--settings <file>`), ví dụ
`{"permissions":{"allow":["command(flutter pub)","command(flutter analyze)","command(flutter test)","command(flutter build)","command(git status)","command(git diff)"]}}`.
Không dùng `--mode accept-edits` cùng allowlist (lệnh bị từ chối), không dùng `--dangerously-skip-permissions`.
