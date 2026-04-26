# Xử lý Task bị Reject

## Vấn đề
Khi staff từ chối task, task vẫn hiển thị trong danh sách công việc của manager với status "rejected".

## Giải pháp đã implement

### ✅ Cách 1: Filter task rejected (Đã làm)

**Backend Changes:**
- File: `src/controllers/task.controller.js`
- Function: `getTasks()`

**Logic:**
```javascript
// Manager/Admin: Hide rejected tasks
if (userRole !== 'staff') {
  filter.status = { $ne: 'rejected' };
}

// Stats also exclude rejected
Task.countDocuments({ status: { $ne: 'rejected' } })
```

**Kết quả:**
- ✅ Task rejected **KHÔNG hiển thị** trong danh sách manager
- ✅ Stats (tổng công việc) **KHÔNG tính** task rejected
- ✅ Task vẫn tồn tại trong database (có thể xem lại)
- ✅ Manager vẫn nhận notification khi staff reject

**Ưu điểm:**
- Giữ lại lịch sử
- Có thể tạo báo cáo về task bị reject
- Manager biết lý do reject qua notification
- Có thể tạo lại task hoặc giao cho người khác

**Nhược điểm:**
- Task vẫn tồn tại trong database (chiếm dung lượng)

---

### ⚠️ Cách 2: Xóa task khỏi database (Không khuyến nghị)

Nếu bạn muốn **XÓA HOÀN TOÀN** task khi staff reject:

#### Option A: Tự động xóa khi reject

**File:** `src/controllers/task.controller.js`

```javascript
// POST /api/tasks/:id/reject - Staff rejects task
const rejectTask = async (req, res, next) => {
  try {
    const { reason } = req.body;
    
    if (!reason || reason.trim() === '') {
      return res.status(400).json({ success: false, message: 'Rejection reason is required' });
    }

    const task = await Task.findById(req.params.id);
    if (!task) {
      return res.status(404).json({ success: false, message: 'Task not found' });
    }

    // Check if user is the assignee
    if (task.assignee.toString() !== req.user._id.toString()) {
      return res.status(403).json({ success: false, message: 'You are not assigned to this task' });
    }

    if (task.status !== 'pending_acceptance') {
      return res.status(400).json({ success: false, message: 'Task is not pending acceptance' });
    }

    // Notify manager BEFORE deleting
    await Notification.create({
      recipient: task.createdBy,
      sender: req.user._id,
      type: 'task_rejected',
      message: `${req.user.name} đã từ chối công việc: "${task.title}". Lý do: ${reason}`,
      refModel: 'Task',
      refId: task._id,
    });

    // Send real-time notification
    await notification.populate('sender', 'name avatarUrl');
    sendNotificationToUser(task.createdBy, {
      _id: notification._id,
      type: notification.type,
      message: notification.message,
      sender: notification.sender,
      refModel: notification.refModel,
      refId: notification.refId,
      isRead: false,
      createdAt: notification.createdAt,
    });

    // DELETE task from database
    await Task.findByIdAndDelete(req.params.id);

    res.json({ success: true, message: 'Task rejected and deleted successfully' });
  } catch (error) {
    next(error);
  }
};
```

**Ưu điểm:**
- Database sạch sẽ
- Không có task "rác"

**Nhược điểm:**
- ❌ Mất lịch sử hoàn toàn
- ❌ Không thể xem lại lý do reject
- ❌ Không thể tạo báo cáo
- ❌ Không thể phân tích tại sao staff hay reject

#### Option B: Manager xóa thủ công

Thêm button "Xóa" trong notification hoặc task detail để manager tự xóa task rejected.

**API Endpoint:**
```javascript
// DELETE /api/tasks/:id/force - Manager force delete rejected task
const forceDeleteTask = async (req, res, next) => {
  try {
    const task = await Task.findById(req.params.id);
    
    if (!task) {
      return res.status(404).json({ success: false, message: 'Task not found' });
    }

    // Only manager can force delete
    if (req.user.role !== 'manager' && req.user.role !== 'admin') {
      return res.status(403).json({ success: false, message: 'Only managers can delete tasks' });
    }

    // Only allow deleting rejected tasks
    if (task.status !== 'rejected') {
      return res.status(400).json({ success: false, message: 'Can only delete rejected tasks' });
    }

    await Task.findByIdAndDelete(req.params.id);
    
    res.json({ success: true, message: 'Task deleted successfully' });
  } catch (error) {
    next(error);
  }
};
```

---

## So sánh các cách

| Tiêu chí | Filter (Cách 1) | Auto Delete | Manual Delete |
|----------|----------------|-------------|---------------|
| Giữ lịch sử | ✅ Có | ❌ Không | ⚠️ Tùy manager |
| Database sạch | ⚠️ Có task rejected | ✅ Sạch | ✅ Sạch |
| Báo cáo | ✅ Có thể | ❌ Không | ⚠️ Khó |
| Phân tích | ✅ Có thể | ❌ Không | ❌ Không |
| Phức tạp | ✅ Đơn giản | ⚠️ Trung bình | ⚠️ Phức tạp |
| Khôi phục | ✅ Dễ | ❌ Không thể | ❌ Không thể |

---

## Khuyến nghị

### ✅ Sử dụng Cách 1 (Filter) - Đã implement

**Lý do:**
1. Giữ lại dữ liệu lịch sử
2. Manager có thể xem lại lý do reject trong notification
3. Có thể tạo báo cáo về:
   - Nhân viên nào hay reject task
   - Loại task nào hay bị reject
   - Lý do reject phổ biến
4. Có thể tạo lại task hoặc giao cho người khác
5. Đơn giản, không cần thêm code

### 📊 Thêm tính năng "Rejected Tasks Report" (Optional)

Nếu muốn xem lại task rejected:

**API Endpoint:**
```javascript
// GET /api/tasks/rejected - Manager views rejected tasks
const getRejectedTasks = async (req, res, next) => {
  try {
    // Only manager can view
    if (req.user.role !== 'manager' && req.user.role !== 'admin') {
      return res.status(403).json({ success: false, message: 'Access denied' });
    }

    const tasks = await Task.find({ 
      status: 'rejected',
      createdBy: req.user._id 
    })
      .populate('assignee', 'name avatarUrl department')
      .sort({ updatedAt: -1 });

    res.json({ success: true, data: tasks });
  } catch (error) {
    next(error);
  }
};
```

**Flutter Screen:**
- Màn hình "Rejected Tasks"
- Hiển thị danh sách task bị reject
- Hiển thị lý do reject
- Button "Giao lại" hoặc "Xóa"

---

## Test Steps

### Test 1: Task rejected không hiển thị

1. **Manager**: Tạo task giao cho staff
2. **Staff**: Reject task với lý do
3. **Manager**: 
   - Pull to refresh dashboard
   - **Kiểm tra**: Task KHÔNG còn trong danh sách
   - **Kiểm tra**: Stats "Tổng công việc" giảm đi 1
   - Vào Notifications
   - **Kiểm tra**: Thấy thông báo reject với lý do

### Test 2: Stats không tính rejected

1. **Manager**: Tạo 5 tasks
2. **Staff**: 
   - Accept 2 tasks
   - Reject 3 tasks
3. **Manager**:
   - **Kiểm tra**: Tổng công việc = 2 (không tính 3 rejected)
   - **Kiểm tra**: Đang thực hiện = 2
   - **Kiểm tra**: Danh sách chỉ có 2 tasks

### Test 3: Notification vẫn hoạt động

1. **Staff**: Reject task
2. **Manager**:
   - **Kiểm tra**: Nhận notification
   - **Kiểm tra**: Notification có lý do reject
   - **Kiểm tra**: Task không còn trong danh sách

---

## Nếu muốn thay đổi

### Chuyển sang Auto Delete:

Uncomment code trong section "Option A" ở trên và thay thế function `rejectTask()`.

### Thêm Manual Delete:

1. Thêm endpoint `forceDeleteTask()` vào `task.controller.js`
2. Thêm route trong `task.routes.js`:
   ```javascript
   router.delete('/:id/force', auth, authorize(['manager', 'admin']), forceDeleteTask);
   ```
3. Thêm button "Xóa" trong Flutter UI

---

## Current Implementation

✅ **Đã implement:** Filter rejected tasks khỏi danh sách

**Files changed:**
- `backend/src/controllers/task.controller.js`

**Changes:**
- Manager không thấy task với status `rejected`
- Stats không tính task rejected
- Task vẫn tồn tại trong database
- Notification vẫn hoạt động bình thường

**Rebuild app để test:**
```bash
# Backend tự động reload (nodemon)
# Flutter: Hot Restart
R
```
