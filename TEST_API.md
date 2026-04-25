# Test API - Kiểm tra Task Notification

## 1. Test Backend API

### Lấy JWT Token (Login)

**Manager Login:**
```bash
curl -X POST http://localhost:3000/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "manager@fourpoint.com",
    "password": "password123"
  }'
```

**Staff Login (Võ Thị Kim Hoa):**
```bash
curl -X POST http://localhost:3000/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "kimhoa@fourpoint.com",
    "password": "password123"
  }'
```

Lưu lại `token` từ response.

### Test API Pending Tasks

**Lấy danh sách task chờ xác nhận (Staff):**
```bash
curl -X GET http://localhost:3000/api/tasks/pending-acceptance \
  -H "Authorization: Bearer <STAFF_JWT_TOKEN>"
```

**Expected Response:**
```json
{
  "success": true,
  "data": [
    {
      "_id": "task_id",
      "title": "don ve sinh khu C",
      "description": "...",
      "status": "pending_acceptance",
      "assignee": {
        "_id": "kimhoa_id",
        "name": "Võ Thị Kim Hoa"
      },
      "createdBy": {
        "_id": "manager_id",
        "name": "Manager Name"
      },
      "priority": "Thấp",
      "deadline": "2026-04-25T16:58:00.000Z",
      "department": "Buồng phòng"
    }
  ]
}
```

### Test API Get All Tasks (Staff)

```bash
curl -X GET http://localhost:3000/api/tasks \
  -H "Authorization: Bearer <STAFF_JWT_TOKEN>"
```

**Expected**: Không có task với status `pending_acceptance` (đã bị filter)

## 2. Debug trong Flutter App

### Thêm debug logs vào task_dashboard_screen.dart

```dart
Future<void> _load() async {
  try {
    setState(() => _isLoading = true);
    final res = await TaskService.getTasks();
    
    // DEBUG: Print response
    print('📋 Tasks response: $res');
    
    // Load pending tasks count for staff
    int pendingCount = 0;
    if (!_isManager()) {
      try {
        final pendingTasks = await TaskService.getPendingAcceptanceTasks();
        pendingCount = pendingTasks.length;
        
        // DEBUG: Print pending tasks
        print('⏳ Pending tasks count: $pendingCount');
        print('⏳ Pending tasks: $pendingTasks');
      } catch (e) {
        print('❌ Error loading pending tasks: $e');
      }
    }
    
    setState(() {
      _tasks = res['data'] as List? ?? [];
      _stats = res['stats'] as Map<String, dynamic>? ?? _stats;
      _pendingCount = pendingCount;
      _isLoading = false;
    });
    
    // DEBUG: Print final state
    print('✅ Final state - tasks: ${_tasks.length}, pending: $_pendingCount');
  } catch (e) {
    print('❌ Error in _load: $e');
    setState(() => _isLoading = false);
  }
}
```

### Xem logs trong VS Code

1. Mở **Debug Console** (View > Debug Console)
2. Run app với debug mode
3. Vào Task Dashboard
4. Pull to refresh
5. Xem logs:
   ```
   📋 Tasks response: {...}
   ⏳ Pending tasks count: 1
   ⏳ Pending tasks: [...]
   ✅ Final state - tasks: 0, pending: 1
   ```

## 3. Test Flow Hoàn Chỉnh

### Step 1: Manager tạo task
1. Login as Manager
2. Click nút + (FAB)
3. Điền form:
   - Tên: "Test task notification"
   - Bộ phận: "Buồng phòng"
   - Người thực hiện: "Võ Thị Kim Hoa"
   - Mức độ: "Cao"
   - Thời hạn: Chọn ngày mai
4. Submit

**Check backend logs:**
```
📨 Notification sent to user <kimhoa_id>: task_assigned
📋 Task assigned notification sent to user <kimhoa_id>
```

### Step 2: Staff kiểm tra
1. **QUAN TRỌNG**: Stop và Run lại app (Hot Restart)
2. Login as Võ Thị Kim Hoa
3. Vào Task Dashboard
4. Pull xuống để refresh

**Expected:**
- ✅ Banner màu cam xuất hiện
- ✅ Text: "Công việc chờ xác nhận"
- ✅ Subtitle: "Bạn có 1 công việc mới"
- ✅ Badge số: "1"

### Step 3: Staff xem chi tiết
1. Click vào banner cam
2. Màn hình "Công việc chờ xác nhận" mở ra
3. Thấy task "Test task notification"
4. Thấy thông tin: người giao, deadline, priority

### Step 4: Staff chấp nhận
1. Click nút "Chấp nhận" (màu xanh)
2. Snackbar hiển thị: "Đã chấp nhận công việc: Test task notification"
3. Task biến mất khỏi pending list
4. Back về dashboard
5. Task xuất hiện trong "DANH SÁCH CÔNG VIỆC"
6. Stats "Đang thực hiện" tăng lên 1

### Step 5: Manager kiểm tra
1. Switch sang Manager account
2. Vào Notifications
3. Thấy notification: "Võ Thị Kim Hoa đã chấp nhận công việc: Test task notification"

## 4. Common Issues & Solutions

### Issue 1: Banner không hiển thị
**Possible causes:**
- App chưa rebuild → **Solution**: Hot Restart (R)
- API không trả về data → **Solution**: Test API với curl
- User không phải staff → **Solution**: Kiểm tra role
- `_pendingCount = 0` → **Solution**: Check logs

### Issue 2: API trả về empty array
**Possible causes:**
- Task không có status `pending_acceptance`
- Assignee ID không khớp với user ID
- Task đã bị accept/reject

**Debug:**
```bash
# Check task trong database
curl -X GET http://localhost:3000/api/tasks \
  -H "Authorization: Bearer <MANAGER_TOKEN>"

# Tìm task với status pending_acceptance
```

### Issue 3: App crash khi click banner
**Possible causes:**
- File `pending_tasks_screen.dart` chưa được import
- Syntax error trong file mới

**Solution:**
```bash
flutter clean
flutter pub get
flutter run
```

### Issue 4: Pull to refresh không load data
**Possible causes:**
- Network error
- Token expired
- Backend không chạy

**Debug:**
- Check backend logs
- Check network inspector
- Re-login để lấy token mới

## 5. Verification Checklist

### Backend ✅
- [ ] Server đang chạy (port 3000)
- [ ] API `/api/tasks/pending-acceptance` hoạt động
- [ ] Task được tạo với status `pending_acceptance`
- [ ] Notification được tạo trong database
- [ ] Socket.IO đã setup (optional)

### Flutter App ✅
- [ ] File `pending_tasks_screen.dart` tồn tại
- [ ] File `task_dashboard_screen.dart` đã import pending screen
- [ ] App đã rebuild (Hot Restart hoặc Run lại)
- [ ] User login đúng account staff
- [ ] Pull to refresh hoạt động

### UI ✅
- [ ] Banner cam hiển thị khi có pending task
- [ ] Badge số hiển thị đúng
- [ ] Click banner mở pending screen
- [ ] Pending screen hiển thị task
- [ ] Nút Accept/Reject hoạt động
- [ ] Sau accept, task xuất hiện trong dashboard

## 6. Quick Test Script

```bash
# 1. Start backend
cd group2_mobile/backend
npm run dev

# 2. Test API
curl http://localhost:3000/api/health

# 3. Login staff
curl -X POST http://localhost:3000/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email":"kimhoa@fourpoint.com","password":"password123"}'

# 4. Get pending tasks (replace TOKEN)
curl -X GET http://localhost:3000/api/tasks/pending-acceptance \
  -H "Authorization: Bearer YOUR_TOKEN_HERE"

# 5. Rebuild Flutter app
cd ../
flutter clean
flutter pub get
flutter run
```
