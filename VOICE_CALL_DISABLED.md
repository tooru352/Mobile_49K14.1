# ⚠️ CHỨC NĂNG GỌI THOẠI - MOCK VERSION

## 🔴 Trạng thái hiện tại:
- Flutter phiên bản **3.41.6** (quá mới, gần như beta)
- Package `flutter_webrtc: ^0.9.48` **không tương thích** với Flutter 3.41.6
- **Giải pháp tạm thời:** Đã tạo **mock version** của WebRTC service

## ✅ Giao diện frontend:
- ✅ Nút gọi điện **HIỂN THỊ** trong chat detail
- ✅ Màn hình gọi thoại với UI đầy đủ (avatar, animation, nút điều khiển)
- ✅ CallManager để quản lý cuộc gọi
- ✅ Socket signaling events đã được tích hợp

## 🎨 Chức năng hiện có:
1. **Nút gọi điện** - Hiển thị trong chat detail screen
2. **Khi bấm nút** - Hiện thông báo "Chức năng gọi thoại đang được phát triển"
3. **UI màn hình gọi** - Đầy đủ với avatar, animation sóng, nút chấp nhận/từ chối
4. **Socket events** - Đã sẵn sàng cho signaling (call_user, accept_call, reject_call, end_call)

## 🔧 Mock Services:
Các file sau đã được tạo dưới dạng **mock/stub** (không dùng flutter_webrtc):
1. `lib/core/services/webrtc_service.dart` - Mock WebRTC service
2. `lib/core/services/call_manager.dart` - Call manager hoàn chỉnh
3. `lib/features/chat/screens/voice_call_screen.dart` - UI màn hình gọi

## 📁 Các file đã khôi phục:
## 📁 Các file đã khôi phục:
1. `lib/core/services/webrtc_service.dart` - Mock version (không dùng flutter_webrtc)
2. `lib/core/services/call_manager.dart` - Hoàn chỉnh
3. `lib/features/chat/screens/voice_call_screen.dart` - UI đầy đủ
4. `lib/features/chat/screens/chat_detail_screen.dart` - Nút gọi điện đã hiển thị
5. `lib/core/widgets/main_screen.dart` - CallManager đã được khởi tạo
6. `pubspec.yaml` - flutter_webrtc vẫn bị comment (không cần thiết cho mock version)

## ✅ Backend đã sẵn sàng:
Backend đã có đầy đủ signaling events cho WebRTC:
- `call_user` - Gọi điện
- `accept_call` - Chấp nhận cuộc gọi
- `reject_call` - Từ chối cuộc gọi
- `end_call` - Kết thúc cuộc gọi
- `ice_candidate` - Trao đổi ICE candidates

File: `backend/src/server.js`

## 🔧 Cách nâng cấp lên WebRTC thật:

### Phương án 1: Đợi flutter_webrtc cập nhật (KHUYẾN NGHỊ)
Đợi package `flutter_webrtc` hỗ trợ Flutter 3.41.6

### Phương án 2: Hạ cấp Flutter
```bash
# Chuyển sang Flutter 3.24.5 (phiên bản ổn định)
cd C:\flutter
git checkout 3.24.5
flutter doctor
```

### Phương án 3: Dùng dịch vụ bên thứ 3
- Agora SDK
- Twilio Voice
- Hoặc tự build WebRTC không dùng package

## 📝 Các bước nâng cấp lên WebRTC thật:

1. **Thêm vào `pubspec.yaml`:**
```yaml
dependencies:
  flutter_webrtc: ^0.11.7
  permission_handler: ^11.0.1
```

2. **Chạy:**
```bash
flutter pub get
```

3. **Thay thế mock code trong `webrtc_service.dart`:**
- Bỏ comment dòng `import 'package:flutter_webrtc/flutter_webrtc.dart';`
- Thay thế các TODO bằng code WebRTC thật:
  - `navigator.mediaDevices.getUserMedia()` để lấy audio stream
  - `createPeerConnection()` để tạo peer connection
  - `createOffer()` và `createAnswer()` cho SDP negotiation
  - `addIceCandidate()` để xử lý ICE candidates

4. **Test lại:**
```bash
flutter run
```

## 📌 Trạng thái hiện tại:
- ✅ Chat realtime hoạt động tốt
- ✅ Tin nhắn chưa đọc (bold + badge count)
- ✅ Socket.IO kết nối ổn định
- ✅ Backend signaling đã sẵn sàng
- ✅ **Nút gọi điện hiển thị** (bấm vào hiện thông báo)
- ✅ **UI màn hình gọi đầy đủ** (avatar, animation, nút điều khiển)
- ⚠️ **WebRTC audio stream chưa hoạt động** (đang dùng mock version)

---

**Ngày cập nhật:** 25/04/2026  
**Trạng thái:** Mock version - UI hoàn chỉnh, chờ WebRTC thật  
**Người thực hiện:** Kiro AI Assistant
