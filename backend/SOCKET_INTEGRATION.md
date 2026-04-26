# Socket.IO Integration Guide - Real-time Notifications

## Overview
Hệ thống đã được tích hợp Socket.IO để gửi thông báo real-time khi manager giao nhiệm vụ cho staff.

## Backend Setup ✅

### 1. Socket Service
- File: `src/services/socket.service.js`
- Xử lý kết nối Socket.IO với authentication
- Gửi thông báo real-time đến user cụ thể

### 2. Events được hỗ trợ

#### `notification` - Thông báo chung
Được gửi khi có bất kỳ thông báo mới nào (task assigned, accepted, rejected, completed)

**Payload:**
```json
{
  "_id": "notification_id",
  "type": "task_assigned",
  "message": "Manager đã giao cho bạn công việc: 'Dọn phòng 101'",
  "sender": {
    "_id": "user_id",
    "name": "Manager Name",
    "avatarUrl": "url"
  },
  "refModel": "Task",
  "refId": "task_id",
  "isRead": false,
  "createdAt": "2024-01-01T00:00:00.000Z"
}
```

#### `task_assigned` - Nhiệm vụ mới được giao
Được gửi khi manager giao nhiệm vụ mới cho staff

**Payload:**
```json
{
  "taskId": "task_id",
  "title": "Dọn phòng 101",
  "description": "Dọn dẹp và sắp xếp lại phòng",
  "priority": "Cao",
  "deadline": "2024-01-01T00:00:00.000Z",
  "department": "Buồng phòng",
  "assignedBy": {
    "_id": "manager_id",
    "name": "Manager Name",
    "avatarUrl": "url"
  }
}
```

#### `task_updated` - Nhiệm vụ được cập nhật
Được gửi khi có thay đổi về task (chưa implement, có thể thêm sau)

### 3. Notification Types
- `task_assigned` - Manager giao nhiệm vụ cho staff
- `task_accepted` - Staff chấp nhận nhiệm vụ
- `task_rejected` - Staff từ chối nhiệm vụ
- `task_completed` - Staff hoàn thành nhiệm vụ

## Mobile App Integration (Flutter)

### 1. Cài đặt package
```yaml
dependencies:
  socket_io_client: ^2.0.3+1
```

### 2. Tạo Socket Service

```dart
import 'package:socket_io_client/socket_io_client.dart' as IO;

class SocketService {
  static final SocketService _instance = SocketService._internal();
  factory SocketService() => _instance;
  SocketService._internal();

  IO.Socket? _socket;
  bool _isConnected = false;

  // Callbacks
  Function(Map<String, dynamic>)? onNotification;
  Function(Map<String, dynamic>)? onTaskAssigned;

  void connect(String token) {
    if (_isConnected) return;

    _socket = IO.io(
      'http://YOUR_SERVER_IP:3000',
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .enableAutoConnect()
          .setAuth({'token': token})
          .build(),
    );

    _socket!.onConnect((_) {
      print('✅ Socket connected');
      _isConnected = true;
    });

    _socket!.onDisconnect((_) {
      print('❌ Socket disconnected');
      _isConnected = false;
    });

    _socket!.onConnectError((error) {
      print('❌ Connection error: $error');
    });

    // Listen for notifications
    _socket!.on('notification', (data) {
      print('📨 Notification received: $data');
      if (onNotification != null) {
        onNotification!(data);
      }
    });

    // Listen for task assignments
    _socket!.on('task_assigned', (data) {
      print('📋 Task assigned: $data');
      if (onTaskAssigned != null) {
        onTaskAssigned!(data);
      }
    });

    _socket!.connect();
  }

  void disconnect() {
    _socket?.disconnect();
    _socket?.dispose();
    _isConnected = false;
  }

  bool get isConnected => _isConnected;
}
```

### 3. Sử dụng trong App

#### Kết nối khi login
```dart
// Sau khi login thành công
final token = await AuthService.login(email, password);
SocketService().connect(token);
```

#### Lắng nghe thông báo
```dart
class TaskScreen extends StatefulWidget {
  @override
  _TaskScreenState createState() => _TaskScreenState();
}

class _TaskScreenState extends State<TaskScreen> {
  @override
  void initState() {
    super.initState();
    
    // Setup notification listener
    SocketService().onNotification = (data) {
      // Show notification banner
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(data['message']),
          action: SnackBarAction(
            label: 'Xem',
            onPressed: () {
              // Navigate to task detail
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => TaskDetailScreen(
                    taskId: data['refId'],
                  ),
                ),
              );
            },
          ),
        ),
      );
      
      // Refresh task list
      _loadTasks();
    };

    // Setup task assigned listener
    SocketService().onTaskAssigned = (data) {
      // Show dialog or notification
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Nhiệm vụ mới'),
          content: Text(
            '${data['assignedBy']['name']} đã giao cho bạn: ${data['title']}'
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Đóng'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => TaskDetailScreen(
                      taskId: data['taskId'],
                    ),
                  ),
                );
              },
              child: Text('Xem chi tiết'),
            ),
          ],
        ),
      );
    };
  }

  @override
  void dispose() {
    SocketService().onNotification = null;
    SocketService().onTaskAssigned = null;
    super.dispose();
  }
}
```

#### Ngắt kết nối khi logout
```dart
void logout() {
  SocketService().disconnect();
  // Clear token and navigate to login
}
```

### 4. Push Notifications (Optional)
Để nhận thông báo khi app đóng, cần tích hợp Firebase Cloud Messaging (FCM):

1. Cài đặt `firebase_messaging`
2. Lưu FCM token vào backend
3. Backend gửi push notification khi user offline

## Testing

### 1. Test Socket Connection
```bash
# Start backend server
cd backend
npm run dev
```

### 2. Test với Postman hoặc Socket.IO Client
```javascript
const io = require('socket.io-client');

const socket = io('http://localhost:3000', {
  auth: {
    token: 'YOUR_JWT_TOKEN'
  }
});

socket.on('connect', () => {
  console.log('Connected');
});

socket.on('notification', (data) => {
  console.log('Notification:', data);
});

socket.on('task_assigned', (data) => {
  console.log('Task assigned:', data);
});
```

### 3. Test Flow
1. Manager login và tạo task mới, giao cho staff
2. Staff app sẽ nhận được:
   - Event `notification` với thông tin thông báo
   - Event `task_assigned` với chi tiết task
3. Staff có thể accept/reject task
4. Manager sẽ nhận được thông báo ngược lại

## Troubleshooting

### Socket không kết nối được
- Kiểm tra server đang chạy
- Kiểm tra token JWT hợp lệ
- Kiểm tra CORS settings
- Kiểm tra firewall/network

### Không nhận được thông báo
- Kiểm tra socket đã connected chưa
- Kiểm tra callback đã được set chưa
- Kiểm tra userId trong database khớp với token

### Connection bị disconnect liên tục
- Kiểm tra network stability
- Implement reconnection logic
- Kiểm tra token expiration

## Next Steps
- [ ] Thêm FCM cho push notifications khi app đóng
- [ ] Thêm badge count cho số thông báo chưa đọc
- [ ] Thêm sound/vibration cho thông báo
- [ ] Thêm notification history
- [ ] Thêm notification settings (mute, filter)
