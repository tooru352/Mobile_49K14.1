# ✅ Tính năng Hoàn thành công việc - Staff

## Yêu cầu
- Staff cần nút "Hoàn thành công việc" ở cuối màn hình chi tiết task
- Khi staff hoàn thành, trạng thái task chuyển sang "completed"
- Manager nhận thông báo khi staff hoàn thành

## Giải pháp đã implement

### 1. Backend (Đã có sẵn ✅)

**API Endpoint:** `POST /api/tasks/:id/complete`

**File:** `backend/src/controllers/task.controller.js`

**Logic:**
```javascript
const completeTask = async (req, res, next) => {
  // Update task status to 'completed'
  task.status = 'completed';
  task.progress = 100;
  task.completedAt = new Date();
  task.confirmedBy = req.user._id;
  
  // Create notification for manager
  await Notification.create({
    recipient: task.createdBy,
    sender: req.user._id,
    type: 'task_completed',
    message: `${req.user.name} đã hoàn thành công việc: "${task.title}"`,
    refModel: 'Task',
    refId: task._id,
  });
  
  // Send real-time notification via Socket.IO
  sendNotificationToUser(task.createdBy, {...});
};
```

**Kết quả:**
- ✅ Task status → `completed`
- ✅ Progress → 100%
- ✅ completedAt → current timestamp
- ✅ Notification được tạo cho manager
- ✅ Real-time notification qua Socket.IO (nếu đã setup)

### 2. Flutter App - Task Detail Screen

**File:** `lib/features/task/screens/task_detail_screen.dart`

**Thay đổi:**

#### A. Thêm nút "Hoàn thành công việc"

```dart
// Nút hoàn thành (chỉ hiển thị nếu status = in_progress)
if (status == 'in_progress')
  Container(
    margin: const EdgeInsets.symmetric(horizontal: 16),
    width: double.infinity,
    child: ElevatedButton.icon(
      onPressed: () => _completeTask(),
      icon: const Icon(Icons.check_circle, size: 24),
      label: const Text(
        'Hoàn thành công việc',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        elevation: 2,
      ),
    ),
  ),
```

**Điều kiện hiển thị:**
- ✅ Chỉ hiển thị khi `status == 'in_progress'`
- ❌ Không hiển thị khi `status == 'completed'` (đã hoàn thành)
- ❌ Không hiển thị khi `status == 'pending_acceptance'` (chưa chấp nhận)

#### B. Function `_completeTask()`

```dart
Future<void> _completeTask() async {
  // 1. Show confirmation dialog
  final confirmed = await showDialog<bool>(...);
  
  if (confirmed == true) {
    // 2. Call API to complete task
    await TaskService.completeTask(widget.taskId);
    
    // 3. Show success message
    ScaffoldMessenger.of(context).showSnackBar(...);
    
    // 4. Reload task to update UI
    await _loadTask();
    
    // 5. Pop back to previous screen
    Navigator.pop(context, true);
  }
}
```

**Flow:**
1. Hiển thị dialog xác nhận
2. Gọi API `completeTask()`
3. Hiển thị snackbar thành công
4. Reload task để cập nhật UI
5. Quay về màn hình trước

## Flow hoàn chỉnh

```
Staff vào Task Detail
    ↓
Task có status = "in_progress"
    ↓
Nút "Hoàn thành công việc" hiển thị ở cuối màn hình
    ↓
Staff click nút
    ↓
Dialog xác nhận xuất hiện:
    "Bạn có chắc chắn muốn đánh dấu công việc này là hoàn thành?"
    [Hủy] [Xác nhận]
    ↓
Staff click "Xác nhận"
    ↓
API call: POST /api/tasks/:id/complete
    ↓
Backend:
    - Task status → "completed"
    - Progress → 100%
    - completedAt → now
    - Tạo notification cho manager
    - Gửi real-time notification
    ↓
Flutter:
    - Snackbar: "Đã hoàn thành công việc" (màu xanh)
    - Reload task
    - Badge status chuyển sang "HOÀN THÀNH" (màu xanh)
    - Nút "Hoàn thành công việc" biến mất
    - Quay về màn hình trước
    ↓
Manager:
    - Nhận notification: "Võ Thị Kim Hoa đã hoàn thành công việc: ..."
    - Badge số trên icon chuông tăng lên
    - Task xuất hiện trong "Hoàn thành" stats
```

## UI Screenshots Description

### Before Complete (status = in_progress)

```
┌─────────────────────────────────────┐
│ ← Chi tiết công việc                │
├─────────────────────────────────────┤
│ 🔧 [Thấp] [ĐANG XỬ LÝ]            │
│    Dọn phòng 101                    │
│    📍 FourPoint Hotel - Phòng 101   │
│                                     │
│ THÔNG TIN CHI TIẾT                  │
│ 🏢 Bộ phận: Buồng phòng            │
│ 👤 Người thực hiện: Võ Thị Kim Hoa │
│ ⏰ Thời hạn: 25/04/2026 10:26      │
│                                     │
│ TIẾN ĐỘ CÔNG VIỆC                  │
│ Mức độ hoàn thành: 50%              │
│ ████████░░░░░░░░                    │
│ Đang thực hiện                      │
│                                     │
│ MÔ TẢ CÔNG VIỆC                     │
│ Dọn dẹp và sắp xếp lại phòng...    │
│                                     │
│ ┌─────────────────────────────────┐ │
│ │ ✓ Hoàn thành công việc          │ │ ← Nút màu xanh
│ └─────────────────────────────────┘ │
└─────────────────────────────────────┘
```

### After Complete (status = completed)

```
┌─────────────────────────────────────┐
│ ← Chi tiết công việc                │
├─────────────────────────────────────┤
│ 🔧 [Thấp] [HOÀN THÀNH]             │ ← Badge xanh lá
│    Dọn phòng 101                    │
│    📍 FourPoint Hotel - Phòng 101   │
│                                     │
│ THÔNG TIN CHI TIẾT                  │
│ 🏢 Bộ phận: Buồng phòng            │
│ 👤 Người thực hiện: Võ Thị Kim Hoa │
│ ⏰ Thời hạn: 25/04/2026 10:26      │
│                                     │
│ TIẾN ĐỘ CÔNG VIỆC                  │
│ Mức độ hoàn thành: 100%             │
│ ████████████████████                │
│ Hoàn thành                          │
│                                     │
│ MÔ TẢ CÔNG VIỆC                     │
│ Dọn dẹp và sắp xếp lại phòng...    │
│                                     │
│ (Nút "Hoàn thành" không còn)        │ ← Nút biến mất
└─────────────────────────────────────┘
```

### Confirmation Dialog

```
┌─────────────────────────────────────┐
│                                     │
│         ⭕ (Icon xanh lá)           │
│                                     │
│      Xác nhận hoàn thành?           │
│                                     │
│  Bạn có chắc chắn muốn đánh dấu     │
│  công việc này là hoàn thành?       │
│                                     │
│  [    Hủy    ]  [  Xác nhận  ]     │
│                                     │
└─────────────────────────────────────┘
```

## Test Steps

### Test 1: Staff hoàn thành task

1. **Staff (Võ Thị Kim Hoa)**:
   - Login vào app
   - Vào Task Dashboard
   - Click vào task "Dọn phòng 101" (status = in_progress)
   - Scroll xuống cuối
   - **Kiểm tra**: Thấy nút "Hoàn thành công việc" màu xanh
   - Click nút
   - **Kiểm tra**: Dialog xác nhận xuất hiện
   - Click "Xác nhận"
   - **Kiểm tra**: Snackbar "Đã hoàn thành công việc" hiển thị
   - **Kiểm tra**: Badge status chuyển sang "HOÀN THÀNH"
   - **Kiểm tra**: Nút "Hoàn thành" biến mất
   - **Kiểm tra**: Progress bar = 100%

2. **Manager**:
   - Pull to refresh dashboard
   - **Kiểm tra**: Icon chuông có badge đỏ
   - Click icon chuông
   - **Kiểm tra**: Thấy notification "Võ Thị Kim Hoa đã hoàn thành công việc: Dọn phòng 101"
   - Icon màu xanh dương 📋
   - Vào dashboard
   - **Kiểm tra**: Stats "Hoàn thành" tăng lên 1

### Test 2: Nút không hiển thị khi task đã hoàn thành

1. **Staff**: Vào task đã hoàn thành
2. **Kiểm tra**: Không thấy nút "Hoàn thành công việc"
3. **Kiểm tra**: Badge status = "HOÀN THÀNH" (màu xanh)

### Test 3: Nút không hiển thị khi task chưa chấp nhận

1. **Staff**: Vào notification
2. Thấy task mới (status = pending_acceptance)
3. Click "Đồng ý" để chấp nhận
4. Task chuyển sang status = "in_progress"
5. Vào task detail
6. **Kiểm tra**: Nút "Hoàn thành công việc" hiển thị

## Code Changes Summary

### File: `task_detail_screen.dart`

**Added:**
```dart
// Function to complete task
Future<void> _completeTask() async { ... }

// Button at bottom of screen
if (status == 'in_progress')
  ElevatedButton.icon(
    onPressed: () => _completeTask(),
    icon: const Icon(Icons.check_circle),
    label: const Text('Hoàn thành công việc'),
    ...
  )
```

**Removed:**
- `_showCompleteDialog()` - Old unused function
- `_DashedLinePainter` - Unused custom painter

## Features

### ✅ Đã hoàn thành
- [x] Nút "Hoàn thành công việc" ở cuối màn hình
- [x] Chỉ hiển thị khi status = "in_progress"
- [x] Dialog xác nhận trước khi hoàn thành
- [x] Gọi API `completeTask()`
- [x] Snackbar thông báo thành công
- [x] Reload task để cập nhật UI
- [x] Badge status chuyển sang "HOÀN THÀNH"
- [x] Progress bar = 100%
- [x] Nút biến mất sau khi hoàn thành
- [x] Manager nhận notification
- [x] Stats "Hoàn thành" tăng lên

### 🎨 UI/UX
- ✅ Nút màu xanh dương, full width
- ✅ Icon check_circle
- ✅ Dialog đẹp với icon xanh lá
- ✅ Snackbar màu xanh với icon
- ✅ Smooth transition khi quay về

## Troubleshooting

### Nút không hiển thị

**Kiểm tra:**
1. Task có status = "in_progress" không?
2. App đã rebuild chưa? (Hot Restart)
3. Task có được load đúng không? (check `_task` variable)

### Click nút không hoạt động

**Kiểm tra:**
1. Console logs có error không?
2. API endpoint có hoạt động không?
3. JWT token còn hợp lệ không?

### Manager không nhận notification

**Kiểm tra:**
1. Backend có tạo notification không? (check logs)
2. Manager có pull to refresh không?
3. API `/api/notifications` có trả về data không?

## API Testing

```bash
# Complete task
curl -X POST http://localhost:3000/api/tasks/<TASK_ID>/complete \
  -H "Authorization: Bearer <STAFF_TOKEN>" \
  -H "Content-Type: application/json"

# Expected response
{
  "success": true,
  "data": {
    "_id": "...",
    "status": "completed",
    "progress": 100,
    "completedAt": "2026-04-25T10:30:00.000Z",
    ...
  }
}

# Check manager notifications
curl -X GET http://localhost:3000/api/notifications \
  -H "Authorization: Bearer <MANAGER_TOKEN>"

# Expected: notification with type "task_completed"
```

## Rebuild Instructions

```bash
# Backend tự động reload (nodemon)

# Flutter: Hot Restart
R

# Or full rebuild
flutter run
```

## Summary

✅ **Staff giờ có thể hoàn thành công việc** bằng cách:
1. Vào task detail
2. Click nút "Hoàn thành công việc"
3. Xác nhận trong dialog

✅ **Manager nhận thông báo** ngay lập tức khi staff hoàn thành

✅ **UI/UX mượt mà** với dialog xác nhận, snackbar, và auto-reload
