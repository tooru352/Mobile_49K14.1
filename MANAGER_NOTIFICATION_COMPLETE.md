# ✅ Manager nhận thông báo từ Staff - Hoàn thành

## Vấn đề đã giải quyết
- ✅ Staff đã nhận được thông báo công việc mới từ Manager
- ✅ Staff có thể Accept/Reject công việc
- ❌ **Manager CHƯA nhận được thông báo** khi Staff Accept/Reject

## Giải pháp đã implement

### 1. Backend (Đã có sẵn ✅)
Backend đã tự động tạo notification khi:
- Staff **Accept** task → Manager nhận notification type `task_accepted`
- Staff **Reject** task → Manager nhận notification type `task_rejected`
- Staff **Complete** task → Manager nhận notification type `task_completed`

### 2. Flutter App - Tích hợp API Notifications

#### File: `notification_screen.dart`

**Thay đổi:**
1. ✅ Thêm import `NotificationService`
2. ✅ Thêm state variables:
   - `_allNotifications` - Danh sách thông báo từ backend
   - `_unreadCount` - Số thông báo chưa đọc
   - `_isLoadingNotifications` - Loading state
3. ✅ Load notifications từ API khi mở màn hình
4. ✅ Hiển thị notifications thực từ backend thay vì dữ liệu giả
5. ✅ Pull-to-refresh để cập nhật
6. ✅ Auto-reload sau khi Accept/Reject task

**Tính năng mới:**
- `_loadNotifications()` - Gọi API `/api/notifications`
- `_buildNotificationFromBackend()` - Render notification từ backend
- `_formatTime()` - Format thời gian (5 phút trước, 1 giờ trước, etc.)
- Icon và màu sắc tự động theo notification type:
  - `task_accepted` → ✅ Xanh lá
  - `task_rejected` → ❌ Đỏ
  - `task_completed` → 📋 Xanh dương
  - `task_assigned` → 📝 Cam

#### File: `task_dashboard_screen.dart`

**Thay đổi:**
1. ✅ Thêm import `NotificationService`
2. ✅ Thêm state variable `_unreadNotificationCount`
3. ✅ Load unread notification count trong `_load()`
4. ✅ Badge trên icon chuông hiển thị:
   - **Staff**: Số pending tasks (công việc chờ xác nhận)
   - **Manager**: Số unread notifications (thông báo chưa đọc)

## Flow hoàn chỉnh

### Scenario 1: Staff Accept Task

```
Manager giao việc cho Staff
    ↓
Staff vào Notifications → Thấy "CÔNG VIỆC MỚI"
    ↓
Staff click "Đồng ý"
    ↓
Backend: Task status → "in_progress"
    ↓
Backend: Tạo notification cho Manager
    {
      type: "task_accepted",
      message: "Võ Thị Kim Hoa đã chấp nhận công việc: Dọn phòng 101",
      sender: staff_id,
      recipient: manager_id
    }
    ↓
Manager mở app → Pull to refresh
    ↓
Icon chuông 🔔 hiển thị badge đỏ số "1"
    ↓
Manager click icon chuông
    ↓
Màn hình Notifications hiển thị:
    ┌─────────────────────────────────────┐
    │ ✅ Võ Thị Kim Hoa đã chấp nhận     │
    │    công việc: Dọn phòng 101        │
    │    Từ: Võ Thị Kim Hoa              │
    │    5 PHÚT TRƯỚC                    │
    └─────────────────────────────────────┘
```

### Scenario 2: Staff Reject Task

```
Manager giao việc cho Staff
    ↓
Staff vào Notifications → Thấy "CÔNG VIỆC MỚI"
    ↓
Staff click "Từ chối"
    ↓
Dialog: Nhập lý do → "Đang bận công việc khác"
    ↓
Backend: Task status → "rejected"
    ↓
Backend: Tạo notification cho Manager
    {
      type: "task_rejected",
      message: "Võ Thị Kim Hoa đã từ chối công việc: Dọn phòng 101. Lý do: Đang bận công việc khác",
      sender: staff_id,
      recipient: manager_id
    }
    ↓
Manager mở app → Pull to refresh
    ↓
Icon chuông 🔔 hiển thị badge đỏ số "1"
    ↓
Manager click icon chuông
    ↓
Màn hình Notifications hiển thị:
    ┌─────────────────────────────────────┐
    │ ❌ Võ Thị Kim Hoa đã từ chối       │
    │    công việc: Dọn phòng 101        │
    │    Lý do: Đang bận công việc khác  │
    │    Từ: Võ Thị Kim Hoa              │
    │    2 PHÚT TRƯỚC                    │
    └─────────────────────────────────────┘
```

### Scenario 3: Staff Complete Task

```
Staff hoàn thành công việc
    ↓
Staff click "Hoàn thành" trong task detail
    ↓
Backend: Task status → "completed"
    ↓
Backend: Tạo notification cho Manager
    {
      type: "task_completed",
      message: "Võ Thị Kim Hoa đã hoàn thành công việc: Dọn phòng 101",
      sender: staff_id,
      recipient: manager_id
    }
    ↓
Manager nhận thông báo tương tự
```

## Notification Types & UI

| Type | Icon | Color | Message Example |
|------|------|-------|-----------------|
| `task_accepted` | ✅ check_circle | Green | "Võ Thị Kim Hoa đã chấp nhận công việc: ..." |
| `task_rejected` | ❌ cancel | Red | "Võ Thị Kim Hoa đã từ chối công việc: ... Lý do: ..." |
| `task_completed` | 📋 assignment_turned_in | Blue | "Võ Thị Kim Hoa đã hoàn thành công việc: ..." |
| `task_assigned` | 📝 assignment | Orange | "Manager đã giao cho bạn công việc: ..." |

## Test Steps

### Test 1: Manager nhận thông báo Accept

1. **Manager**: Tạo task mới giao cho "Võ Thị Kim Hoa"
2. **Staff (Kim Hoa)**: 
   - Rebuild app (Hot Restart)
   - Login → Vào Notifications
   - Click "Đồng ý" cho task
3. **Manager**:
   - Pull to refresh dashboard
   - **Kiểm tra**: Icon chuông có badge đỏ số "1"
   - Click icon chuông
   - **Kiểm tra**: Thấy thông báo "Võ Thị Kim Hoa đã chấp nhận công việc: ..."
   - Icon màu xanh lá ✅

### Test 2: Manager nhận thông báo Reject

1. **Manager**: Tạo task mới
2. **Staff**: 
   - Vào Notifications
   - Click "Từ chối"
   - Nhập lý do: "Không đủ thời gian"
   - Confirm
3. **Manager**:
   - Pull to refresh
   - **Kiểm tra**: Badge tăng lên
   - Vào Notifications
   - **Kiểm tra**: Thấy thông báo từ chối với lý do
   - Icon màu đỏ ❌

### Test 3: Badge count

1. **Manager**: Tạo 3 tasks giao cho staff khác nhau
2. **Staff 1**: Accept task 1
3. **Staff 2**: Reject task 2
4. **Staff 3**: Accept task 3
5. **Manager**:
   - Pull to refresh
   - **Kiểm tra**: Badge hiển thị số "3"
   - Vào Notifications
   - **Kiểm tra**: Thấy 3 thông báo mới

## Code Changes Summary

### 1. `notification_screen.dart`
```dart
// Added
import '../../../core/services/notification_service.dart';

// State variables
List<dynamic> _allNotifications = [];
int _unreadCount = 0;
bool _isLoadingNotifications = false;

// Methods
Future<void> _loadNotifications() async { ... }
Widget _buildNotificationFromBackend(Map<String, dynamic> notification) { ... }
String _formatTime(String isoDate) { ... }

// Updated
_buildAllNotifications() // Now loads from backend
_buildUnreadNotifications() // Now filters unread from backend
```

### 2. `task_dashboard_screen.dart`
```dart
// Added
import '../../../core/services/notification_service.dart';

// State variable
int _unreadNotificationCount = 0;

// Updated _load()
final notifRes = await NotificationService.getNotifications();
unreadCount = notifRes['unreadCount'] as int? ?? 0;

// Updated badge logic
if ((_isManager() && _unreadNotificationCount > 0) || 
    (!_isManager() && _pendingCount > 0))
```

## Features

### ✅ Đã hoàn thành
- [x] Staff nhận thông báo công việc mới
- [x] Staff Accept/Reject trong Notifications
- [x] Manager nhận thông báo Accept từ Staff
- [x] Manager nhận thông báo Reject từ Staff (kèm lý do)
- [x] Manager nhận thông báo Complete từ Staff
- [x] Badge số trên icon chuông (Staff: pending, Manager: unread)
- [x] Pull-to-refresh để cập nhật
- [x] Icon và màu sắc theo notification type
- [x] Format thời gian (5 phút trước, 1 giờ trước, etc.)
- [x] Tab "Tất cả" và "Chưa đọc"

### ⏳ Có thể thêm sau
- [ ] Mark notification as read (click vào notification)
- [ ] Delete notification (swipe to delete)
- [ ] Socket.IO cho real-time notification
- [ ] Push notification (FCM) khi app đóng
- [ ] Sound/vibration khi có notification mới
- [ ] Badge count trên app icon

## Troubleshooting

### Manager không thấy thông báo

**Kiểm tra:**
1. App đã rebuild chưa? (Hot Restart)
2. Pull to refresh dashboard
3. Kiểm tra backend logs xem notification có được tạo không
4. Test API:
   ```bash
   curl -H "Authorization: Bearer <MANAGER_TOKEN>" \
        http://localhost:3000/api/notifications
   ```

### Badge không hiển thị

**Kiểm tra:**
1. `_unreadNotificationCount > 0` (Manager)
2. `_pendingCount > 0` (Staff)
3. API có trả về `unreadCount` không
4. Reload app

### Notification hiển thị sai icon/màu

**Kiểm tra:**
1. Backend có gửi đúng `type` không
2. Switch case trong `_buildNotificationFromBackend()` có đầy đủ không
3. Console logs để debug

## API Endpoints Used

1. **GET /api/notifications**
   - Lấy danh sách thông báo
   - Response: `{ data: [...], unreadCount: 3 }`

2. **PATCH /api/notifications/:id/read**
   - Đánh dấu đã đọc (chưa implement UI)

3. **PATCH /api/notifications/read-all**
   - Đánh dấu tất cả đã đọc (chưa implement UI)

4. **DELETE /api/notifications/:id**
   - Xóa thông báo (chưa implement UI)

## Rebuild Instructions

```bash
# Stop app
Shift + F5

# Run app
F5

# Or Hot Restart
R (trong terminal)
```

## Summary

✅ **Manager giờ đã nhận được thông báo** khi Staff:
- Chấp nhận công việc (✅ màu xanh)
- Từ chối công việc (❌ màu đỏ, kèm lý do)
- Hoàn thành công việc (📋 màu xanh dương)

✅ **Badge số** trên icon chuông hiển thị số thông báo chưa đọc

✅ **Pull-to-refresh** để cập nhật thông báo mới

✅ **UI đẹp** với icon và màu sắc phù hợp từng loại thông báo
