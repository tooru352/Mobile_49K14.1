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
  const hashedPw = await bcrypt.hash('123456', 12);

  const users = await User.insertMany([
    // 6 Staff
    {
      name: 'Đoàn Xuân Toàn',
      email: 'xuantoan@fourpoint.com',
      phone: '0967890123',
      password: hashedPw,
      department: 'Quản lý',
      role: 'staff',
      jobTitle: 'Nhân viên',
      isOnline: false,
    },
    {
      name: 'Nguyễn Văn An',
      email: 'vanan@fourpoint.com',
      phone: '0912345679',
      password: hashedPw,
      department: 'Buồng phòng',
      role: 'staff',
      jobTitle: 'Nhân viên Buồng phòng',
      isOnline: false,
    },
    {
      name: 'Võ Thị Kim Hoa',
      email: 'kimhoa@fourpoint.com',
      phone: '0990123456',
      password: hashedPw,
      department: 'Lễ tân',
      role: 'staff',
      jobTitle: 'Nhân viên Lễ tân',
      isOnline: false,
      avatarUrl: 'https://heucollege.edu.vn/upload/2025/02/avatar-gai-xinh-4.webp',
    },
    {
      name: 'Đoàn Thị Anh Thư',
      email: 'anhthu@fourpoint.com',
      phone: '0989012345',
      password: hashedPw,
      department: 'Lễ tân',
      role: 'staff',
      jobTitle: 'Nhân viên Lễ tân',
      isOnline: false,
      avatarUrl: 'https://heucollege.edu.vn/upload/2025/02/avatar-gai-xinh-4.webp',
    },
    {
      name: 'Nguyễn Đình Khoa',
      email: 'dinhkhoa@fourpoint.com',
      phone: '0934567891',
      password: hashedPw,
      department: 'Kỹ thuật',
      role: 'staff',
      jobTitle: 'Kỹ thuật viên',
      isOnline: false,
    },
    {
      name: 'Trần Linh Đan',
      email: 'linhdan@fourpoint.com',
      phone: '0923456780',
      password: hashedPw,
      department: 'Dịch vụ phòng',
      role: 'staff',
      jobTitle: 'Nhân viên Dịch vụ phòng',
      isOnline: false,
    },
    // 2 Manager
    {
      name: 'Nguyễn Nhật Hạ',
      email: 'nhatha@fourpoint.com',
      phone: '0923456789',
      password: hashedPw,
      department: 'Quản lý',
      role: 'manager',
      jobTitle: 'Quản lý bộ phận',
      isOnline: false,
      avatarUrl: 'https://heucollege.edu.vn/upload/2025/02/avatar-gai-xinh-4.webp',
    },
    {
      name: 'Phạm Xuân Thương',
      email: 'xuanthuong@fourpoint.com',
      phone: '0901234567',
      password: hashedPw,
      department: 'Quản lý',
      role: 'manager',
      jobTitle: 'Quản lý Tổng thể',
      isOnline: false,
      avatarUrl: 'https://heucollege.edu.vn/upload/2025/02/avatar-gai-xinh-4.webp',
    },
  ]);
  console.log(`✅ Created ${users.length} users`);

  const [toan, an, kimhoa, thu, khoa, dan, ha, thuong] = users;

  // ── Posts ──────────────────────────────────────────────────────────────────
  const posts = await Post.insertMany([
    {
      author: toan._id,
      title: 'Thông báo: Đào tạo quy trình check-in mới',
      content:
        'Chào các bạn trong bộ phận lễ tân! Từ ngày mai (05/02), chúng ta sẽ áp dụng quy trình check-in mới để tối ưu thời gian phục vụ khách. Buổi đào tạo sẽ diễn ra vào 14:00 tại phòng họp tầng 2. Mong mọi người sắp xếp tham gia đầy đủ nhé!',
      audience: 'toan_khach_san',
      likes: [ha._id, khoa._id, an._id],
      commentCount: 3,
    },
    {
      author: ha._id,
      title: 'Chúc mừng đội ngũ xuất sắc tháng 1!',
      content:
        'Xin chúc mừng các bạn Nguyễn Văn An, Võ Thị Kim Hoa và Nguyễn Đình Khoa đã hoàn thành xuất sắc các mục tiêu tháng 1. Các bạn là tấm gương sáng cho toàn bộ đội ngũ. Tiếp tục phát huy nhé!',
      audience: 'toan_khach_san',
      likes: [toan._id, khoa._id],
      commentCount: 5,
    },
    {
      author: khoa._id,
      title: 'Lịch bảo trì hệ thống điều hòa',
      content:
        'Thông báo: Hệ thống điều hòa tầng 3-5 sẽ được bảo trì vào ngày 15/02 từ 22:00 đến 06:00 ngày hôm sau. Trong thời gian này, các phòng trên tầng 3-5 sẽ được chuyển sang các phòng khác. Xin cảm ơn sự hợp tác!',
      audience: 'toan_khach_san',
      likes: [thuong._id],
      commentCount: 2,
    },
  ]);
  console.log(`✅ Created ${posts.length} posts`);

  // ── Tasks ──────────────────────────────────────────────────────────────────
  const tasks = await Task.insertMany([
    {
      title: 'Chuẩn bị báo cáo tháng 1',
      description: 'Tổng hợp dữ liệu và chuẩn bị báo cáo chi tiết cho tháng 1',
      department: 'Khác',
      assignee: ha._id,
      createdBy: thuong._id,
      deadline: new Date('2026-02-05'),
      priority: 'Cao',
      status: 'in_progress',
      progress: 40,
      location: 'Phòng họp tầng 2',
      acceptedAt: new Date('2026-01-28'),
    },
    {
      title: 'Kiểm tra thiết bị phòng 301-310',
      description: 'Kiểm tra và bảo trì thiết bị điều hòa, TV, minibar',
      department: 'Kỹ thuật',
      assignee: khoa._id,
      createdBy: thuong._id,
      deadline: new Date('2026-02-03'),
      priority: 'Trung bình',
      status: 'pending',
      progress: 0,
      location: 'Tầng 3, phòng 301-310',
    },
    {
      title: 'Cập nhật danh sách khách hàng VIP',
      description: 'Cập nhật thông tin khách hàng VIP mới cho tháng 2',
      department: 'Dịch vụ phòng',
      assignee: dan._id,
      createdBy: thuong._id,
      deadline: new Date('2026-02-01'),
      priority: 'Thấp',
      status: 'completed',
      progress: 100,
      location: 'Văn phòng lễ tân',
      acceptedAt: new Date('2026-01-25'),
      completedAt: new Date('2026-01-31'),
    },
    {
      title: 'Vệ sinh khu vực hồ bơi',
      description: 'Vệ sinh và kiểm tra an toàn khu vực hồ bơi trước giờ mở cửa',
      department: 'Dịch vụ phòng',
      assignee: an._id,
      createdBy: ha._id,
      deadline: new Date('2026-02-10'),
      priority: 'Trung bình',
      status: 'pending_acceptance',
      progress: 0,
      location: 'Khu vực hồ bơi tầng 1',
    },
    {
      title: 'Sửa chữa thang máy số 2',
      description: 'Kiểm tra và sửa chữa thang máy số 2 bị lỗi cửa',
      department: 'Kỹ thuật',
      assignee: khoa._id,
      createdBy: thuong._id,
      deadline: new Date('2026-02-04'),
      priority: 'Khẩn cấp',
      status: 'in_progress',
      progress: 60,
      location: 'Thang máy số 2, sảnh chính',
      acceptedAt: new Date('2026-02-01'),
    },
    {
      title: 'Đào tạo nhân viên mới quy trình check-in',
      description: 'Hướng dẫn 2 nhân viên mới về quy trình check-in tiêu chuẩn',
      department: 'Lễ tân',
      assignee: kimhoa._id,
      createdBy: ha._id,
      deadline: new Date('2026-02-07'),
      priority: 'Cao',
      status: 'in_progress',
      progress: 30,
      location: 'Quầy lễ tân tầng 1',
      acceptedAt: new Date('2026-02-02'),
    },
  ]);
  console.log(`✅ Created ${tasks.length} tasks`);

  // ── Schedules ──────────────────────────────────────────────────────────────
  const currentMonday = new Date();
  currentMonday.setDate(currentMonday.getDate() - currentMonday.getDay() + 1);
  currentMonday.setHours(0, 0, 0, 0);

  const scheduleShifts = [
    { employee: toan._id, days: ['M5', 'M5', 'A1', 'A1', 'E9', 'DO', 'DO'] },
    { employee: khoa._id, days: ['A1', 'A1', 'E9', 'E9', 'M5', 'M5', 'DO'] },
    { employee: an._id, days: ['E9', 'E9', 'M5', 'M5', 'A1', 'A1', 'DO'] },
    { employee: kimhoa._id, days: ['M5', 'A1', 'E9', 'DO', 'M5', 'A1', 'E9'] },
    { employee: dan._id, days: ['A1', 'E9', 'M5', 'M5', 'A1', 'E9', 'DO'] },
  ];

  const schedule = await Schedule.create({
    weekStart: currentMonday,
    createdBy: thuong._id,
    shifts: scheduleShifts,
  });
  console.log('✅ Created schedule for current week');

  console.log('\n✅ Seed data completed successfully!');
  process.exit(0);
};

seed().catch((err) => {
  console.error('❌ Seed error:', err);
  process.exit(1);
});
