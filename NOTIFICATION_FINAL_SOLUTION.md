# ✅ Giải pháp cuối cùng: Thông báo công việc mới cho Staff

## Yêu cầu
Khi Manager giao công việc mới cho Staff, Staff nhận thông báo **trong màn hình Notifications** (icon chuông 🔔), không cần banner riêng.

## Giải pháp đã implement

### 1. ❌ Đã XÓA: Banner cam trong Dashboard
- Không còn hiển thị banner "Công việc chờ xác nhận" trong dashboard
- Dashboard chỉ hiển thị 2 stats cards: "Đang thực hiện" và "Hoàn thành"

### 2. ✅ Badge số trên icon Notification
- Icon chuông 🔔 trong AppBar hiển thị badge đỏ với số lượng công việc chờ xác nhận
- Badge tự động cập nhật khi có task mới hoặc sau khi accept/reject
- Badge chỉ hiển thị cho Staff, không hiển thị cho Manager

### 3. ✅ Màn hình Notifications với Accept/Reject
**File**: `lib/features/task/screens/notification_screen.dart`

**Tính năng:**
- Tab "Tất cả": Hiển thị tất cả thông báo + pending tasks
- Tab "Chưa đọc": Chỉ hiển thị pending tasks (công việc chờ xác nhận)
- Mỗi pending task hiển thị:
  - Icon công việc
  - Label "CÔNG VIỆC MỚI" màu xanh
  - Badge priority (Thấp/Trung bình/Cao/Khẩn cấp)
  - Tiêu đề công việc
  - Mô tả ngắn
  - Người giao việc
  - 2 nút: "Từ chối" (đỏ) và "Đồng ý" (xanh)

**UI Design:**
- Card màu trắng với border xanh
- Shadow nhẹ để nổi bật
- Nút "Từ chối": Outline button màu đỏ
- Nút "Đồng ý": Filled button màu xanh
- Khi từ chối: Popup yêu cầu nhập lý do

## Flow hoàn chỉnh

```
Manager tạo task mới
    ↓
Backend: status = "pending_acceptance"
    ↓
Backend: Tạo notification trong database
    ↓
Staff mở app
    ↓
Dashboard load → API call getPendingAcceptanceTasks()
    ↓
Icon chuông 🔔 hiển thị badge đỏ số "3"
    ↓
Staff click icon chuông
    ↓
Màn hình Notifications mở ra
    ↓
Tab "Chưa đọc" hiển thị 3 công việc chờ xác nhận
    ↓
Staff xem chi tiết từng task
    ↓
Staff chọn:
    ├─ "Đồng ý" → Task chuyển sang "in_progress" → Xuất hiện trong dashboard
    └─ "Từ chối" → Nhập lý do → Task chuyển sang "rejected" → Manager nhận thông báo
    ↓
Badge số giảm xuống (3 → 2 → 1 → 0)
    ↓
Khi badge = 0 → Badge biến mất
```

## Code Changes

### File: `task_dashboard_screen.dart`

**Thay đổi:**
1. ✅ Xóa banner cam khỏi `_buildStatsSection()`
2. ✅ Thêm badge số trên icon notification trong AppBar
3. ✅ Badge chỉ hiển thị khi `_pendingCount > 0`
4. ✅ Reload data sau khi quay về từ notification screen

**Code snippet - Badge trên icon:**
```dart
Stack(
  clipBehavior: Clip.none,
  children: [
    IconButton(
      icon: const Icon(Icons.notifications_outlined, color: Colors.black),
      onPressed: () async {
        await Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationScreen()));
        _load(); // Reload after returning
      },
    ),
    if (_pendingCount > 0)
      Positioned(
        top: 8,
        right: 8,
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: const BoxDecoration(
            color: Colors.red,
            shape: BoxShape.circle,
          ),
          constraints: const BoxConstraints(
            minWidth: 18,
            minHeight: 18,
          ),
          child: Text(
            '$_pendingCount',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
  ],
),
```

### File: `notification_screen.dart`

**Đã có sẵn:**
- ✅ Load pending tasks từ API
- ✅ Hiển thị trong tab "Tất cả" và "Chưa đọc"
- ✅ UI card đẹp với border xanh
- ✅ Nút Accept/Reject
- ✅ Dialog nhập lý do khi reject
- ✅ Snackbar thông báo thành công/lỗi
- ✅ Auto reload sau khi accept/reject

## Test Steps

### 1. Manager tạo task
1. Login as Manager
2. Click nút + (FAB)
3. Tạo task mới:
   - Tên: "Dọn phòng 101"
   - Người thực hiện: "Võ Thị Kim Hoa"
   - Mức độ: "Cao"
4. Submit

### 2. Staff kiểm tra notification
1. **QUAN TRỌNG**: Rebuild app (Hot Restart - nhấn R)
2. Login as Võ Thị Kim Hoa
3. Vào Task Dashboard
4. Pull xuống để refresh
5. **Kiểm tra**: Icon chuông 🔔 có badge đỏ số "1"

### 3. Staff xem và xử lý
1. Click icon chuông 🔔
2. Màn hình Notifications mở ra
3. Tab "Chưa đọc" hiển thị task "Dọn phòng 101"
4. Xem thông tin: tiêu đề, mô tả, người giao, priority
5. Click "Đồng ý"
6. Snackbar: "Đã chấp nhận công việc: Dọn phòng 101"
7. Task biến mất khỏi notifications
8. Back về dashboard
9. **Kiểm tra**: Badge biến mất, task xuất hiện trong danh sách

### 4. Test từ chối
1. Manager tạo task mới
2. Staff vào Notifications
3. Click "Từ chối"
4. Dialog hiện ra
5. Nhập lý do: "Đang bận công việc khác"
6. Click "Từ chối"
7. Snackbar: "Đã từ chối công việc: ..."
8. Task biến mất
9. Manager nhận notification với lý do

## UI Screenshots Description

### Dashboard (Staff)
```
┌─────────────────────────────────────┐
│ ⭐ FourPoint Hotel          🔔³  🔍 │ ← Badge số 3 trên icon chuông
│    HỆ THỐNG QUẢN LÝ NỘI BỘ          │
├─────────────────────────────────────┤
│                                     │
│ ┌──────────────┐ ┌──────────────┐  │
│ │ 🔄 Đang thực │ │ ✅ Hoàn thành│  │
│ │    hiện      │ │              │  │
│ │      0       │ │      0       │  │
│ └──────────────┘ └──────────────┘  │
│                                     │
│ DANH SÁCH CÔNG VIỆC                 │
│ (empty)                             │
└─────────────────────────────────────┘
```

### Notification Screen (Staff)
```
┌─────────────────────────────────────┐
│ ← Thông báo                    ⚙️   │
│ ─────────────────────────────────── │
│   Tất cả  │  Chưa đọc               │
├─────────────────────────────────────┤
│ ┌─────────────────────────────────┐ │
│ │ 📋 CÔNG VIỆC MỚI    [Cao]      │ │ ← Border xanh
│ │ Dọn phòng 101                   │ │
│ │ Dọn dẹp và sắp xếp lại phòng    │ │
│ │ 👤 Từ: Manager Name             │ │
│ │                                 │ │
│ │ [Từ chối]      [Đồng ý]        │ │ ← Nút action
│ └─────────────────────────────────┘ │
│                                     │
│ ┌─────────────────────────────────┐ │
│ │ 📋 CÔNG VIỆC MỚI    [Khẩn cấp] │ │
│ │ Sửa điều hòa phòng 402          │ │
│ │ ...                             │ │
│ └─────────────────────────────────┘ │
└─────────────────────────────────────┘
```

## Advantages của giải pháp này

✅ **Tập trung**: Tất cả thông báo ở một nơi
✅ **Rõ ràng**: Badge số cho biết có bao nhiêu task chờ
✅ **Tiện lợi**: Accept/Reject ngay trong notification
✅ **Không làm rối dashboard**: Dashboard chỉ hiển thị task đã accept
✅ **Phù hợp UX**: Giống các app phổ biến (Facebook, Instagram, etc.)

## Troubleshooting

### Badge không hiển thị
- Kiểm tra app đã rebuild chưa (Hot Restart)
- Pull to refresh dashboard
- Kiểm tra API `/api/tasks/pending-acceptance` có trả về data không

### Notification screen trống
- Kiểm tra user đang login có phải staff không
- Kiểm tra task có đúng assignee ID không
- Kiểm tra backend logs

### Accept/Reject không hoạt động
- Kiểm tra network connection
- Kiểm tra JWT token còn hợp lệ không
- Xem console logs để debug

## Files Changed

1. ✅ `lib/features/task/screens/task_dashboard_screen.dart`
   - Xóa banner cam
   - Thêm badge trên icon notification
   - Reload sau khi quay về từ notification

2. ✅ `lib/features/task/screens/notification_screen.dart`
   - Đã có sẵn tính năng pending tasks
   - UI đẹp với nút Accept/Reject
   - Không cần thay đổi gì

3. ❌ `lib/features/task/screens/pending_tasks_screen.dart`
   - File này không cần thiết nữa
   - Có thể xóa (optional)

## Next Steps (Optional)

1. ⏳ Tích hợp Socket.IO cho real-time notification
2. ⏳ Push notification (FCM) khi app đóng
3. ⏳ Sound/vibration khi có notification mới
4. ⏳ Badge count trên app icon (iOS/Android)
5. ⏳ Mark notification as read
6. ⏳ Delete notification
