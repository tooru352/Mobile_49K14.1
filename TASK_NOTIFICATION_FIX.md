# Fix: Staff không nhận được thông báo task từ Manager

## Vấn đề
- Manager giao việc cho staff (Võ Thị Kim Hoa)
- Staff không thấy task trong danh sách công việc
- Màn hình hiển thị "Chưa có công việc nào"

## Nguyên nhân
1. **Backend API filter**: API `/api/tasks` đã filter ra các task có status `pending_acceptance` cho staff
2. **Flutter app**: Chỉ hiển thị task đã được chấp nhận (status = `in_progress`, `completed`)
3. **Thiếu UI**: Không có màn hình để staff xem và chấp nhận/từ chối task mới

## Giải pháp đã implement

### 1. Tạo màn hình "Công việc chờ xác nhận"
**File mới**: `lib/features/task/screens/pending_tasks_screen.dart`

Tính năng:
- ✅ Hiển thị danh sách task với status `pending_acceptance`
- ✅ Hiển thị đầy đủ thông tin: tiêu đề, mô tả, người giao, deadline, địa điểm
- ✅ Nút "Chấp nhận" - Chuyển task sang `in_progress`
- ✅ Nút "Từ chối" - Yêu cầu nhập lý do và chuyển sang `rejected`
- ✅ Pull-to-refresh để cập nhật danh sách
- ✅ UI đẹp với màu sắc theo priority

### 2. Cập nhật Dashboard
**File**: `lib/features/task/screens/task_dashboard_screen.dart`

Thay đổi:
- ✅ Thêm biến `_pendingCount` để đếm số task chờ xác nhận
- ✅ Load pending tasks count khi staff login
- ✅ Hiển thị banner nổi bật màu cam khi có task chờ xác nhận
- ✅ Click vào banner để mở màn hình pending tasks
- ✅ Badge hiển thị số lượng task chờ

## Cách sử dụng

### Cho Staff (Võ Thị Kim Hoa):
1. **Login vào app**
2. **Vào màn hình Task Dashboard**
3. **Thấy banner màu cam** "Công việc chờ xác nhận" với số lượng
4. **Click vào banner** để xem chi tiết
5. **Chọn "Chấp nhận"** hoặc **"Từ chối"** cho mỗi task
6. Sau khi chấp nhận, task sẽ xuất hiện trong danh sách "Đang thực hiện"

### Cho Manager:
1. **Tạo task mới** và giao cho staff
2. Task được tạo với status `pending_acceptance`
3. **Thông báo được lưu vào database** (notification)
4. **Staff nhận được thông báo** khi mở app
5. Khi staff chấp nhận/từ chối, **manager nhận thông báo ngược lại**

## Flow hoàn chỉnh

```
Manager tạo task
    ↓
Backend: status = "pending_acceptance"
    ↓
Backend: Tạo notification cho staff
    ↓
Staff mở app → Pull data
    ↓
Dashboard hiển thị banner cam "Công việc chờ xác nhận (1)"
    ↓
Staff click banner → Màn hình Pending Tasks
    ↓
Staff xem chi tiết task
    ↓
Staff chọn:
    - Chấp nhận → status = "in_progress" → Xuất hiện trong danh sách chính
    - Từ chối → status = "rejected" → Manager nhận thông báo
    ↓
Manager nhận notification về quyết định của staff
```

## Test Steps

### Test 1: Manager giao việc
1. Login as Manager
2. Tạo task mới: "Dọn phòng 101"
3. Chọn assignee: "Võ Thị Kim Hoa"
4. Priority: "Cao"
5. Submit

**Expected**: Task được tạo thành công

### Test 2: Staff nhận việc
1. Login as Võ Thị Kim Hoa (staff)
2. Vào Task Dashboard
3. **Kiểm tra**: Có banner màu cam "Công việc chờ xác nhận (1)"
4. Click vào banner
5. **Kiểm tra**: Thấy task "Dọn phòng 101"
6. Click "Chấp nhận"

**Expected**: 
- Task biến mất khỏi pending list
- Task xuất hiện trong dashboard chính
- Manager nhận notification

### Test 3: Staff từ chối việc
1. Manager tạo task mới
2. Staff vào Pending Tasks
3. Click "Từ chối"
4. Nhập lý do: "Đang bận công việc khác"
5. Confirm

**Expected**:
- Task biến mất khỏi pending list
- Manager nhận notification với lý do từ chối

## Lưu ý

### Hiện tại (Chưa có Socket.IO)
- Staff cần **pull-to-refresh** hoặc **mở lại app** để thấy task mới
- Không có thông báo real-time

### Tương lai (Sau khi tích hợp Socket.IO)
- Staff nhận thông báo **ngay lập tức** khi manager giao việc
- Popup/banner hiển thị ngay trên màn hình
- Không cần refresh

## Next Steps

1. ✅ **DONE**: Tạo màn hình pending tasks
2. ✅ **DONE**: Cập nhật dashboard với banner
3. ⏳ **TODO**: Tích hợp Socket.IO cho real-time notification
4. ⏳ **TODO**: Thêm push notification (FCM) khi app đóng
5. ⏳ **TODO**: Thêm sound/vibration cho notification
6. ⏳ **TODO**: Badge count trên app icon

## Troubleshooting

### Staff vẫn không thấy task
1. Kiểm tra staff đã login đúng account chưa
2. Pull-to-refresh màn hình dashboard
3. Kiểm tra backend logs xem task có được tạo không
4. Kiểm tra assignee ID có đúng không

### Banner không hiển thị
1. Kiểm tra `_pendingCount > 0`
2. Kiểm tra API `/api/tasks/pending-acceptance` có trả về data không
3. Restart app

### Không chấp nhận/từ chối được
1. Kiểm tra network connection
2. Kiểm tra JWT token còn hợp lệ không
3. Xem console logs để debug
