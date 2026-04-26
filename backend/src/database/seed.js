require('dotenv').config({ path: require('path').join(__dirname, '../../.env') });
const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');
const User = require('../models/User');
const Post = require('../models/Post');
const Task = require('../models/Task');
const Schedule = require('../models/Schedule');
const Notification = require('../models/Notification');

const connectDB = require('./connection');

const seed = async () => {
  await connectDB();

  // Clear existing data
  await Promise.all([
    User.deleteMany(),
    Post.deleteMany(),
    Task.deleteMany(),
    Schedule.deleteMany(),
    Notification.deleteMany(),
  ]);
  console.log('🗑️  Cleared existing data');

  // ── Users ──────────────────────────────────────────────────────────────────
  const hashedPw = await bcrypt.hash('password123', 12);

  const users = await User.insertMany([
    {
      name: 'Nguyễn Văn Minh',
      email: 'minh@fourpoint.com',
      phone: '0912345678',
      password: hashedPw,
      department: 'Lễ tân',
      role: 'manager',
      jobTitle: 'Quản lý Lễ tân',
      isOnline: true,
    },
    {
      name: 'Nguyễn Nhật Hạ',
      email: 'ha@fourpoint.com',
      phone: '0923456789',
      password: hashedPw,
      department: 'Quản lý',
      role: 'manager',
      jobTitle: 'Quản lý bộ phận',
      isOnline: true,
      avatarUrl: 'https://heucollege.edu.vn/upload/2025/02/avatar-gai-xinh-4.webp',
    },
    {
      name: 'Trần Thị Lan',
      email: 'lan@fourpoint.com',
      phone: '0934567890',
      password: hashedPw,
      department: 'Buồng phòng',
      role: 'staff',
      jobTitle: 'Nhân viên Buồng phòng',
      isOnline: true,
    },
    {
      name: 'Phạm Văn Tú',
      email: 'tu@fourpoint.com',
      phone: '0945678901',
      password: hashedPw,
      department: 'Kỹ thuật',
      role: 'staff',
      jobTitle: 'Kỹ thuật viên',
      isOnline: true,
    },
    {
      name: 'Lê Thị Mai',
      email: 'mai@fourpoint.com',
      phone: '0956789012',
      password: hashedPw,
      department: 'Buồng phòng',
      role: 'staff',
      jobTitle: 'Trưởng bộ phận Housekeeping',
      isOnline: true,
    },
    {
      name: 'Đoàn Xuân Toàn',
      email: 'toan@fourpoint.com',
      phone: '0967890123',
      password: hashedPw,
      department: 'Quản lý',
      role: 'admin',
      jobTitle: 'Quản lý Tổng thể',
      isOnline: true,
    },
    {
      name: 'Hoàng Thị Hoa',
      email: 'hoa@fourpoint.com',
      phone: '0978901234',
      password: hashedPw,
      department: 'Kế toán',
      role: 'staff',
      jobTitle: 'Kế toán viên',
      isOnline: true,
    },
    {
      name: 'Đoàn Thị Anh Thư',
      email: 'thu@fourpoint.com',
      phone: '0989012345',
      password: hashedPw,
      department: 'Lễ tân',
      role: 'staff',
      jobTitle: 'Nhân viên Lễ tân',
      isOnline: true,
      avatarUrl: 'https://heucollege.edu.vn/upload/2025/02/avatar-gai-xinh-4.webp',
    },
    {
      name: 'Võ Thị Kim Hoa',
      email: 'kimhoa@fourpoint.com',
      phone: '0990123456',
      password: hashedPw,
      department: 'Lễ tân',
      role: 'staff',
      jobTitle: 'Nhân viên Lễ tân',
      isOnline: true,
      avatarUrl: 'https://heucollege.edu.vn/upload/2025/02/avatar-gai-xinh-4.webp',
    },
    {
      name: 'Phạm Xuân Thương',
      email: 'thuong@fourpoint.com',
      phone: '0901234567',
      password: hashedPw,
      department: 'Quản lý',
      role: 'staff',
      jobTitle: 'Quản lý Tổng thể',
      isOnline: true,
      avatarUrl: 'https://heucollege.edu.vn/upload/2025/02/avatar-gai-xinh-4.webp',
    },
    {
      name: 'Nguyễn Văn An',
      email: 'an@fourpoint.com',
      phone: '0912345679',
      password: hashedPw,
      department: 'Buồng phòng',
      role: 'staff',
      jobTitle: 'Nhân viên Buồng phòng',
      isOnline: true,
    },
    {
      name: 'Trần Linh Đan',
      email: 'dan@fourpoint.com',
      phone: '0923456780',
      password: hashedPw,
      department: 'Dịch vụ phòng',
      role: 'staff',
      jobTitle: 'Nhân viên Dịch vụ phòng',
      isOnline: true,
    },
    {
      name: 'Nguyễn Đình Khoa',
      email: 'khoa@fourpoint.com',
      phone: '0934567891',
      password: hashedPw,
      department: 'Kỹ thuật',
      role: 'staff',
      jobTitle: 'Kỹ thuật viên',
      isOnline: true,
    },
    {
      name: 'Lê Minh Tuấn',
      email: 'tuan@fourpoint.com',
      phone: '0945678902',
      password: hashedPw,
      department: 'Kỹ thuật',
      role: 'staff',
      jobTitle: 'Bảo trì Kỹ thuật',
      isOnline: true,
    },
    {
      name: 'Võ Thành Tùng',
      email: 'tung@fourpoint.com',
      phone: '0956789013',
      password: hashedPw,
      department: 'Bảo vệ',
      role: 'staff',
      jobTitle: 'Giám sát An ninh',
      isOnline: true,
    },
    {
      name: 'Bùi Thị Ngọc',
      email: 'ngoc@fourpoint.com',
      phone: '0967890124',
      password: hashedPw,
      department: 'Lễ tân',
      role: 'staff',
      jobTitle: 'Nhân viên Lễ tân',
      isOnline: false,
    },
    {
      name: 'Mai Phương',
      email: 'phuong@fourpoint.com',
      phone: '0978901235',
      password: hashedPw,
      department: 'Lễ tân',
      role: 'staff',
      jobTitle: 'Nhân viên Lễ tân',
      isOnline: false,
    },
    {
      name: 'Anh Tuấn',
      email: 'anhtu@fourpoint.com',
      phone: '0989012346',
      password: hashedPw,
      department: 'Quản lý',
      role: 'manager',
      jobTitle: 'Quản lý Sảnh',
      isOnline: false,
    },
    {
      name: 'Hoàng Yến',
      email: 'yen@fourpoint.com',
      phone: '0990123457',
      password: hashedPw,
      department: 'Marketing',
      role: 'staff',
      jobTitle: 'Chăm sóc Khách hàng',
      isOnline: false,
    },
    {
      name: 'Bảo Ngọc',
      email: 'baongoc@fourpoint.com',
      phone: '0901234568',
      password: hashedPw,
      department: 'Kế toán',
      role: 'staff',
      jobTitle: 'Kế toán viên',
      isOnline: false,
    },
  ]);
  console.log(`✅ Created ${users.length} users`);

  const [minh, ha, lan, tu, mai, toan, hoa, thu, kimhoa, thuong, an, dan, khoa, tuan, tung] = users;

  // ── Posts ──────────────────────────────────────────────────────────────────
  const posts = await Post.insertMany([
    {
      author: minh._id,
      title: 'Thông báo: Đào tạo quy trình check-in mới',
      content:
        'Chào các bạn trong bộ phận lễ tân! Từ ngày mai (05/02), chúng ta sẽ áp dụng quy trình check-in mới để tối ưu thời gian phục vụ khách. Buổi đào tạo sẽ diễn ra vào 14:00 tại phòng họp tầng 2. Mong mọi người sắp xếp tham gia đầy đủ nhé!',
      audience: 'toan_khach_san',
      likes: [ha._id, tu._id, lan._id],
      commentCount: 3,
    },
    {
      author: ha._id,
      title: 'Chúc mừng đội ngũ xuất sắc tháng 1!',
      content:
        'Xin chúc mừng các bạn Nguyễn Thị Lan, Phạm Văn Tú và Lê Thị Mai đã hoàn thành xuất sắc nhiệm vụ trong tháng vừa qua. Đặc biệt, phòng 501-520 đạt điểm đánh giá hoàn hảo từ khách hàng. Cảm ơn sự tận tâm của các bạn!',
      audience: 'toan_khach_san',
      taggedUsers: [lan._id, tu._id, mai._id],
      likes: [minh._id, toan._id, hoa._id, tu._id, mai._id],
      commentCount: 5,
    },
  ]);
  console.log(`✅ Created ${posts.length} posts`);

  // ── Tasks ──────────────────────────────────────────────────────────────────
  const now = new Date();
  const tasks = await Task.insertMany([
    {
      title: 'Kiểm tra hệ thống điều hòa Phòng 402',
      description: 'Bồn cầu phòng 402 bị rò rỉ nước liên tục từ bể chứa. Cần kiểm tra van xả và bộ phận phao ngắt nước.',
      department: 'Kỹ thuật',
      assignee: tu._id,
      createdBy: ha._id,
      priority: 'Cao',
      status: 'pending_acceptance',
      progress: 0,
      location: 'FourPoint Hotel - Phòng 402',
      deadline: new Date(now.getTime() + 2 * 60 * 60 * 1000),
    },
    {
      title: 'Dọn dẹp sảnh tiệc tầng 2',
      description: 'Dọn dẹp và sắp xếp lại sảnh tiệc tầng 2 sau sự kiện tối qua.',
      department: 'Buồng phòng',
      assignee: lan._id,
      createdBy: ha._id,
      priority: 'Trung bình',
      status: 'pending_acceptance',
      progress: 0,
      location: 'FourPoint Hotel - Tầng 2',
      deadline: new Date(now.getTime() + 24 * 60 * 60 * 1000),
    },
    {
      title: 'Rò rỉ nước lớn tại phòng tắm',
      description: 'Khách báo rò rỉ nước tại phòng 301. Cần xử lý ngay.',
      department: 'Kỹ thuật',
      assignee: toan._id,
      createdBy: ha._id,
      priority: 'Khẩn cấp',
      status: 'pending_acceptance',
      progress: 0,
      location: 'FourPoint Hotel - Phòng 301',
      deadline: new Date(now.getTime() + 30 * 60 * 1000),
    },
    {
      title: 'Dọn phòng Deluxe 402',
      description: 'Dọn phòng và chuẩn bị cho khách mới nhận phòng lúc 14:00.',
      department: 'Buồng phòng',
      assignee: mai._id,
      createdBy: ha._id,
      priority: 'Cao',
      status: 'completed',
      progress: 100,
      location: 'FourPoint Hotel - Phòng 402',
      deadline: new Date(now.getTime() - 2 * 60 * 60 * 1000),
      completedAt: new Date(now.getTime() - 3 * 60 * 60 * 1000),
      confirmedBy: ha._id,
      acceptedAt: new Date(now.getTime() - 5 * 60 * 60 * 1000),
    },
    {
      title: 'Kiểm tra thiết bị phòng họp',
      description: 'Kiểm tra máy chiếu và hệ thống âm thanh phòng họp tầng 3.',
      department: 'Kỹ thuật',
      assignee: minh._id,
      createdBy: ha._id,
      priority: 'Trung bình',
      status: 'in_progress',
      progress: 50,
      location: 'FourPoint Hotel - Tầng 3',
      deadline: new Date(now.getTime() + 4 * 60 * 60 * 1000),
      acceptedAt: new Date(now.getTime() - 1 * 60 * 60 * 1000),
    },
  ]);
  console.log(`✅ Created ${tasks.length} tasks`);

  // ── Schedule ───────────────────────────────────────────────────────────────
  const getMonday = (d) => {
    const date = new Date(d);
    const day = date.getDay();
    const diff = date.getDate() - day + (day === 0 ? -6 : 1);
    return new Date(date.getFullYear(), date.getMonth(), diff);
  };

  const currentMonday = getMonday(now);
  const shiftPatterns = [
    ['M5', 'M5', 'A1', 'A1', 'E9', 'DO', 'DO'],
    ['A1', 'A1', 'M5', 'E9', 'E9', 'DO', 'M5'],
    ['E9', 'M5', 'M5', 'A1', 'DO', 'A1', 'E9'],
    ['DO', 'E9', 'A1', 'M5', 'M5', 'E9', 'A1'],
    ['M5', 'DO', 'E9', 'E9', 'A1', 'M5', 'DO'],
    ['A1', 'M5', 'DO', 'M6SS', 'M5', 'A1', 'E9'],
    ['M6SS', 'A1', 'M5', 'DO', 'E9', 'M6SS', 'M5'],
  ];

  const employees = [minh, ha, lan, tu, mai, toan, hoa, thu, kimhoa, thuong, an, dan, khoa, tuan, tung];
  const scheduleShifts = employees.map((emp, i) => ({
    employee: emp._id,
    days: shiftPatterns[i % shiftPatterns.length],
  }));
  
  await Schedule.create({
    weekStart: currentMonday,
    createdBy: toan._id,
    shifts: scheduleShifts,
  });
  console.log('✅ Created schedule for current week');

  // ── Notifications ──────────────────────────────────────────────────────────
  await Notification.insertMany([
    {
      recipient: ha._id,
      sender: minh._id,
      type: 'like_post',
      message: `${minh.name} đã thích bài viết của bạn`,
      refModel: 'Post',
      refId: posts[0]._id,
      isRead: false,
    },
    {
      recipient: ha._id,
      sender: tu._id,
      type: 'comment_post',
      message: `${tu.name} đã bình luận: "Quy trình này áp dụng cho cả ca đêm luôn đúng không?"`,
      refModel: 'Post',
      refId: posts[0]._id,
      isRead: false,
    },
    {
      recipient: tu._id,
      sender: ha._id,
      type: 'task_assigned',
      message: `${ha.name} đã giao cho bạn công việc: "Kiểm tra hệ thống điều hòa Phòng 402"`,
      refModel: 'Task',
      refId: tasks[0]._id,
      isRead: false,
    },
    {
      recipient: minh._id,
      sender: ha._id,
      type: 'task_assigned',
      message: `${ha.name} đã giao cho bạn công việc: "Kiểm tra thiết bị phòng họp"`,
      refModel: 'Task',
      refId: tasks[4]._id,
      isRead: false,
    },
  ]);
  console.log('✅ Created notifications');

  console.log('\n🎉 Seed completed successfully!');
  console.log('📧 Login credentials (all use password: password123):');
  users.forEach((u) => console.log(`   ${u.email} — ${u.role}`));

  await mongoose.disconnect();
};

seed().catch((err) => {
  console.error('Seed error:', err);
  process.exit(1);
});
