# Hướng dẫn cập nhật Database

## Các thay đổi đã thực hiện:

### 1. Cập nhật danh sách tin nhắn (Chat List)
- ✅ Tin nhắn mới sẽ hiện lên đầu tiên
- ✅ Tin nhắn chưa đọc được in đậm và hiển thị ưu tiên
- ✅ Thời gian hiển thị theo múi giờ Việt Nam (UTC+7)
- ✅ Định dạng thời gian: SA (Sáng) / CH (Chiều) thay vì 24h

### 2. Cập nhật thời gian trong tin nhắn
- ✅ Tất cả tin nhắn hiển thị thời gian theo múi giờ Việt Nam
- ✅ Định dạng: "5:30 SA", "2:45 CH"
- ✅ Hiển thị "Vừa xong" cho tin nhắn dưới 1 phút
- ✅ Hiển thị "X phút trước" cho tin nhắn dưới 1 giờ

### 3. Thêm người dùng mới với ảnh đại diện
Đã thêm 3 người dùng mới:
- **Đoàn Thị Anh Thư** (thu@fourpoint.com)
- **Võ Thị Kim Hoa** (kimhoa@fourpoint.com)
- **Phạm Xuân Thương** (thuong@fourpoint.com)

Tất cả đều có ảnh đại diện: https://heucollege.edu.vn/upload/2025/02/avatar-gai-xinh-4.webp

## Cách chạy lại seed database:

### Bước 1: Mở terminal trong thư mục backend
```bash
cd backend
```

### Bước 2: Chạy lệnh seed
```bash
npm run seed
```

### Bước 3: Kiểm tra kết quả
Bạn sẽ thấy output như sau:
```
🗑️  Cleared existing data
✅ Created 10 users
✅ Created 2 posts
✅ Created 4 tasks
✅ Created schedule for current week
✅ Created notifications

🎉 Seed completed successfully!
📧 Login credentials (all use password: password123):
   minh@fourpoint.com — manager
   ha@fourpoint.com — staff
   ...
   thu@fourpoint.com — staff
   kimhoa@fourpoint.com — staff
   thuong@fourpoint.com — staff
```

### Bước 4: Khởi động lại server
```bash
npm run dev
```

## Thông tin đăng nhập mới:

| Email | Password | Tên | Bộ phận |
|-------|----------|-----|---------|
| thu@fourpoint.com | password123 | Đoàn Thị Anh Thư | Lễ tân |
| kimhoa@fourpoint.com | password123 | Võ Thị Kim Hoa | Lễ tân |
| thuong@fourpoint.com | password123 | Phạm Xuân Thương | Lễ tân |

## Lưu ý:
- Lệnh `npm run seed` sẽ **XÓA TẤT CẢ** dữ liệu cũ và tạo mới
- Nếu bạn muốn giữ dữ liệu cũ, đừng chạy seed
- Thay vào đó, bạn có thể tạo user mới thông qua API hoặc giao diện admin

## Kiểm tra trên ứng dụng Flutter:

1. Mở ứng dụng và đăng nhập
2. Vào màn hình **Tin nhắn**
3. Kiểm tra:
   - Thanh "ĐANG HOẠT ĐỘNG" có hiển thị các user mới với ảnh đại diện
   - Nhấp vào ảnh đại diện để mở chat
   - Thời gian tin nhắn hiển thị đúng định dạng SA/CH
   - Tin nhắn mới nhất lên đầu
   - Tin nhắn chưa đọc được in đậm

## Nếu gặp lỗi:

### Lỗi: "MongoDB connection error"
- Kiểm tra MongoDB đang chạy
- Kiểm tra file `.env` có đúng MONGODB_URI

### Lỗi: "User validation failed"
- Có thể do email bị trùng
- Chạy lại `npm run seed` để xóa hết và tạo mới

### Ảnh đại diện không hiển thị
- Kiểm tra URL ảnh có truy cập được không
- Thử mở link trong trình duyệt: https://heucollege.edu.vn/upload/2025/02/avatar-gai-xinh-4.webp
