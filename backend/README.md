# FourPoint Hotel — Backend API

REST API cho hệ thống quản lý nội bộ khách sạn FourPoint, xây dựng bằng **Node.js + Express + MongoDB**.

## Cấu trúc thư mục

```
backend/
├── src/
│   ├── server.js              # Entry point
│   ├── app.js                 # Express app setup
│   ├── database/
│   │   ├── connection.js      # MongoDB connection
│   │   └── seed.js            # Seed dữ liệu mẫu
│   ├── models/
│   │   ├── User.js
│   │   ├── Post.js
│   │   ├── Comment.js
│   │   ├── Conversation.js
│   │   ├── Message.js
│   │   ├── Task.js
│   │   ├── Schedule.js
│   │   └── Notification.js
│   ├── controllers/           # Business logic
│   ├── routes/                # Route definitions
│   └── middleware/
│       ├── auth.middleware.js  # JWT authentication
│       ├── error.middleware.js # Global error handler
│       └── upload.middleware.js # Multer file upload
└── uploads/                   # Uploaded images
```

## Cài đặt

```bash
cd backend
npm install
cp .env.example .env
# Chỉnh sửa .env với MongoDB URI và JWT secret của bạn
```

## Chạy server

```bash
# Development (auto-reload)
npm run dev

# Production
npm start

# Seed dữ liệu mẫu
npm run seed
```

## Tài khoản mẫu (sau khi seed)

| Email | Mật khẩu | Role |
|-------|----------|------|
| toan@fourpoint.com | password123 | admin |
| minh@fourpoint.com | password123 | manager |
| ha@fourpoint.com | password123 | staff |
| tu@fourpoint.com | password123 | staff |

---

## API Endpoints

### 🔐 Auth
| Method | Endpoint | Mô tả |
|--------|----------|-------|
| POST | `/api/auth/register` | Đăng ký tài khoản |
| POST | `/api/auth/login` | Đăng nhập |
| POST | `/api/auth/logout` | Đăng xuất |
| GET | `/api/auth/me` | Lấy thông tin user hiện tại |
| PATCH | `/api/auth/change-password` | Đổi mật khẩu |

### 👥 Users
| Method | Endpoint | Mô tả |
|--------|----------|-------|
| GET | `/api/users` | Danh sách nhân viên (filter: department, search, isOnline) |
| GET | `/api/users/:id` | Chi tiết nhân viên |
| PATCH | `/api/users/:id` | Cập nhật thông tin |
| DELETE | `/api/users/:id` | Vô hiệu hóa tài khoản (admin) |

### 📝 Posts
| Method | Endpoint | Mô tả |
|--------|----------|-------|
| GET | `/api/posts` | Danh sách bài viết (search, page, limit) |
| GET | `/api/posts/:id` | Chi tiết bài viết |
| POST | `/api/posts` | Tạo bài viết (multipart/form-data) |
| PATCH | `/api/posts/:id` | Chỉnh sửa bài viết |
| DELETE | `/api/posts/:id` | Xóa bài viết |
| POST | `/api/posts/:id/like` | Like / Unlike bài viết |
| GET | `/api/posts/:id/likes` | Danh sách người đã like |

### 💬 Comments
| Method | Endpoint | Mô tả |
|--------|----------|-------|
| GET | `/api/posts/:postId/comments` | Danh sách bình luận (kèm replies) |
| POST | `/api/posts/:postId/comments` | Tạo bình luận / reply |
| PATCH | `/api/posts/:postId/comments/:commentId` | Chỉnh sửa bình luận |
| DELETE | `/api/posts/:postId/comments/:commentId` | Xóa bình luận |
| POST | `/api/posts/:postId/comments/:commentId/like` | Like bình luận |

### 💬 Chat
| Method | Endpoint | Mô tả |
|--------|----------|-------|
| GET | `/api/chats/conversations` | Danh sách cuộc trò chuyện |
| POST | `/api/chats/conversations` | Tạo cuộc trò chuyện mới |
| GET | `/api/chats/conversations/:id/messages` | Lịch sử tin nhắn |
| POST | `/api/chats/conversations/:id/messages` | Gửi tin nhắn |
| PATCH | `/api/chats/messages/:id` | Chỉnh sửa tin nhắn |
| DELETE | `/api/chats/messages/:id` | Thu hồi tin nhắn (cho mọi người) |
| POST | `/api/chats/messages/:id/delete-for-me` | Xóa tin nhắn (chỉ cho mình) |

### ✅ Tasks
| Method | Endpoint | Mô tả |
|--------|----------|-------|
| GET | `/api/tasks` | Danh sách công việc + thống kê (filter: status, priority, department) |
| GET | `/api/tasks/:id` | Chi tiết công việc |
| POST | `/api/tasks` | Tạo công việc (manager+) |
| PATCH | `/api/tasks/:id` | Cập nhật công việc |
| POST | `/api/tasks/:id/complete` | Đánh dấu hoàn thành |
| DELETE | `/api/tasks/:id` | Xóa công việc (manager+) |

### 📅 Schedules
| Method | Endpoint | Mô tả |
|--------|----------|-------|
| GET | `/api/schedules` | Tất cả lịch làm việc |
| GET | `/api/schedules/:weekStart` | Lịch theo tuần (vd: `2026-04-14`) |
| POST | `/api/schedules` | Tạo lịch tuần (manager+) |
| PATCH | `/api/schedules/:weekStart` | Sửa lịch tuần (manager+) |
| DELETE | `/api/schedules/:weekStart` | Xóa lịch tuần (manager+) |

### 🔔 Notifications
| Method | Endpoint | Mô tả |
|--------|----------|-------|
| GET | `/api/notifications` | Danh sách thông báo |
| PATCH | `/api/notifications/read-all` | Đánh dấu tất cả đã đọc |
| PATCH | `/api/notifications/:id/read` | Đánh dấu đã đọc |
| DELETE | `/api/notifications/:id` | Xóa thông báo |

---

## Authentication

Tất cả các endpoint (trừ `/api/auth/register` và `/api/auth/login`) đều yêu cầu JWT token:

```
Authorization: Bearer <token>
```

## Phân quyền

| Role | Quyền |
|------|-------|
| `staff` | Xem, tạo bài viết, chat, cập nhật công việc được giao |
| `manager` | Tất cả của staff + tạo/xóa task, tạo/sửa/xóa lịch |
| `admin` | Toàn quyền + quản lý user |

## Upload ảnh

Gửi request dạng `multipart/form-data`:
- Bài viết: field `image`
- Avatar: field `avatar`

File được lưu tại `/uploads/` và truy cập qua `http://localhost:3000/uploads/<filename>`.
