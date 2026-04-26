require('dotenv').config({ path: require('path').join(__dirname, '../../.env') });
const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');
const User = require('../models/User');
const connectDB = require('./connection');

const usersToCreate = [
  // 6 Staff
  {
    name: 'Đoàn Xuân Toàn',
    email: 'xuantoan@fourpoint.com',
    password: '123456',
    role: 'staff',
    department: 'Quản lý',
    jobTitle: 'Nhân viên',
    phone: '0900000001',
  },
  {
    name: 'Nguyễn Văn An',
    email: 'vanan@fourpoint.com',
    password: '123456',
    role: 'staff',
    department: 'Buồng phòng',
    jobTitle: 'Nhân viên Buồng phòng',
    phone: '0900000002',
  },
  {
    name: 'Võ Thị Kim Hoa',
    email: 'kimhoa@fourpoint.com',
    password: '123456',
    role: 'staff',
    department: 'Lễ tân',
    jobTitle: 'Nhân viên Lễ tân',
    phone: '0900000003',
  },
  {
    name: 'Đoàn Thị Anh Thư',
    email: 'anhthu@fourpoint.com',
    password: '123456',
    role: 'staff',
    department: 'Lễ tân',
    jobTitle: 'Nhân viên Lễ tân',
    phone: '0900000004',
  },
  {
    name: 'Nguyễn Đình Khoa',
    email: 'dinhkhoa@fourpoint.com',
    password: '123456',
    role: 'staff',
    department: 'Kỹ thuật',
    jobTitle: 'Kỹ thuật viên',
    phone: '0900000005',
  },
  {
    name: 'Trần Linh Đan',
    email: 'linhdan@fourpoint.com',
    password: '123456',
    role: 'staff',
    department: 'Dịch vụ phòng',
    jobTitle: 'Nhân viên Dịch vụ phòng',
    phone: '0900000006',
  },
  // 2 Manager
  {
    name: 'Nguyễn Nhật Hạ',
    email: 'nhatha@fourpoint.com',
    password: '123456',
    role: 'manager',
    department: 'Quản lý',
    jobTitle: 'Quản lý',
    phone: '0900000007',
  },
  {
    name: 'Phạm Xuân Thương',
    email: 'xuanthuong@fourpoint.com',
    password: '123456',
    role: 'manager',
    department: 'Quản lý',
    jobTitle: 'Quản lý',
    phone: '0900000008',
  },
];

const run = async () => {
  await connectDB();

  const hashedPw = await bcrypt.hash('123456', 12);

  let created = 0;
  let updated = 0;

  for (const u of usersToCreate) {
    const existing = await User.findOne({ email: u.email });
    if (existing) {
      // Cập nhật thông tin + reset password
      existing.name = u.name;
      existing.role = u.role;
      existing.department = u.department;
      existing.jobTitle = u.jobTitle;
      existing.password = hashedPw;
      existing.isActive = true;
      existing.isOnline = true;
      await existing.save({ validateBeforeSave: false });
      console.log(`🔄 Đã cập nhật: ${u.email} (${u.role})`);
      updated++;
    } else {
      await User.create({
        name: u.name,
        email: u.email,
        password: hashedPw,
        role: u.role,
        department: u.department,
        jobTitle: u.jobTitle,
        phone: u.phone,
        isActive: true,
        isOnline: true,
      });
      console.log(`✅ Đã tạo mới: ${u.email} (${u.role})`);
      created++;
    }
  }

  console.log(`\n🎉 Hoàn tất! Tạo mới: ${created}, Cập nhật: ${updated}`);
  console.log('\n📋 Danh sách tài khoản (password: 123456):');
  console.log('--- Staff ---');
  usersToCreate.filter(u => u.role === 'staff').forEach(u =>
    console.log(`   ${u.email} | ${u.name}`)
  );
  console.log('--- Manager ---');
  usersToCreate.filter(u => u.role === 'manager').forEach(u =>
    console.log(`   ${u.email} | ${u.name}`)
  );

  await mongoose.disconnect();
};

run().catch(err => {
  console.error('Lỗi:', err.message);
  process.exit(1);
});
