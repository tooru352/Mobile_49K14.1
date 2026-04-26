# Hướng dẫn Rebuild App sau khi thay đổi code

## Vấn đề
Sau khi thêm code mới (pending_tasks_screen.dart), app vẫn chạy code cũ và không hiển thị banner "Công việc chờ xác nhận".

## Giải pháp: Rebuild App

### Cách 1: Hot Restart (Khuyến nghị - Nhanh nhất)

**Trong VS Code:**
1. Mở terminal trong VS Code
2. Nhấn phím `R` (shift + r) để Hot Restart
3. Hoặc nhấn `r` để Hot Reload (nếu chỉ thay đổi UI nhỏ)

**Hoặc:**
- Click nút "Hot Restart" (⚡) trong Debug toolbar
- Shortcut: `Ctrl+Shift+F5` (Windows) hoặc `Cmd+Shift+F5` (Mac)

### Cách 2: Stop và Run lại

1. **Stop app hiện tại:**
   - Click nút Stop (⬛) màu đỏ trong Debug toolbar
   - Hoặc nhấn `Shift+F5`

2. **Run lại app:**
   - Nhấn `F5`
   - Hoặc Run > Start Debugging
   - Hoặc click nút Run (▶️)

### Cách 3: Rebuild từ Terminal

```bash
# Vào thư mục project
cd group2_mobile

# Stop app nếu đang chạy (Ctrl+C)

# Rebuild và run
flutter run

# Hoặc run trên device cụ thể
flutter run -d <device_id>

# Xem danh sách devices
flutter devices
```

### Cách 4: Clean Build (Nếu các cách trên không work)

```bash
cd group2_mobile

# Clean build cache
flutter clean

# Get dependencies
flutter pub get

# Run app
flutter run
```

## Sau khi Rebuild

### Kiểm tra Staff (Võ Thị Kim Hoa):

1. **Login vào app** với account Kim Hoa
2. **Vào Task Dashboard**
3. **Pull xuống để refresh** (swipe down)
4. **Kiểm tra:**
   - ✅ Có thấy banner màu cam "Công việc chờ xác nhận (1)" không?
   - ✅ Click vào banner có mở màn hình pending tasks không?
   - ✅ Có thấy task "don ve sinh khu C" không?

### Nếu vẫn không thấy banner:

**Debug steps:**

1. **Kiểm tra API trả về data:**
   ```bash
   # Test API pending tasks
   curl -H "Authorization: Bearer <JWT_TOKEN>" \
        http://localhost:3000/api/tasks/pending-acceptance
   ```

2. **Kiểm tra logs trong Flutter:**
   - Mở Debug Console trong VS Code
   - Xem có error nào không
   - Kiểm tra API response

3. **Kiểm tra file có được import đúng không:**
   - File `pending_tasks_screen.dart` phải tồn tại
   - File `task_dashboard_screen.dart` phải có import:
     ```dart
     import 'package:group2_mobile/features/task/screens/pending_tasks_screen.dart';
     ```

4. **Force refresh trong app:**
   - Pull xuống màn hình dashboard
   - Hoặc logout và login lại

## Troubleshooting

### Error: "Cannot find pending_tasks_screen.dart"
```bash
flutter pub get
flutter clean
flutter run
```

### Error: Build failed
```bash
# Xóa build cache
flutter clean

# Xóa .dart_tool
rm -rf .dart_tool

# Get dependencies lại
flutter pub get

# Run
flutter run
```

### App crash khi mở
- Kiểm tra console logs
- Kiểm tra có syntax error không
- Kiểm tra imports đầy đủ chưa

### Banner không hiển thị dù đã rebuild
1. Kiểm tra `_pendingCount > 0`
2. Kiểm tra API `/api/tasks/pending-acceptance` có trả về data không
3. Kiểm tra user đang login có phải staff không
4. Kiểm tra task có đúng assignee ID không

## Lưu ý quan trọng

⚠️ **Hot Reload vs Hot Restart:**
- **Hot Reload (r)**: Chỉ cập nhật UI, không rebuild toàn bộ app
- **Hot Restart (R)**: Restart app, rebuild state mới
- **Full Rebuild**: Stop và run lại, rebuild toàn bộ

⚠️ **Khi nào cần Full Rebuild:**
- Thêm file mới (như pending_tasks_screen.dart)
- Thay đổi dependencies trong pubspec.yaml
- Thay đổi native code (Android/iOS)
- Thay đổi assets

⚠️ **Khi nào Hot Restart là đủ:**
- Thay đổi logic trong file Dart hiện có
- Thay đổi UI
- Thay đổi state management

## Quick Commands

```bash
# Hot Reload
r

# Hot Restart
R

# Quit
q

# Help
h
```
