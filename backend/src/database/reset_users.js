require('dotenv').config({ path: require('path').join(__dirname, '../../.env') });
const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');
const User = require('../models/User');
const connectDB = require('./connection');

const resetUsers = async () => {
  try {
    await connectDB();
    
    // Xóa tất cả user hiện tại
    await User.deleteMany({});
    console.log('🗑️  Đã xóa tất cả user cũ');

    // Hash mật khẩu 123456
    const hashedPassword = await bcrypt.hash('123456', 12);

    // Tạo danh sách user mới
    const newUsers = [
      // 6 Staff
      {
        name: 'Đoàn Xuân Toàn',
        email: 'xuantoan@fourpoint.com',
        phone: '0901234567',
        password: hashedPassword,
        department: 'Lễ tân',
        role: 'staff',
        jobTitle: 'Nhân viên lễ tân',
        isOnline: false,
        isActive: true,
      },
      {
        name: 'Nguyễn Văn An',
        email: 'vanan@fourpoint.com',
        phone: '0902345678',
        password: hashedPassword,
        department: 'Buồng phòng',
        role: 'staff',
        jobTitle: 'Nhân viên buồng phòng',
        isOnline: false,
        isActive: true,
      },
      {
        name: 'Võ Thị Kim Hoa',
        email: 'kimhoa@fourpoint.com',
        phone: '0903456789',
        password: hashedPassword,
        department: 'Lễ tân',
        role: 'staff',
        jobTitle: 'Nhân viên lễ tân',
        isOnline: false,
        isActive: true,
      },
      {
        name: 'Đoàn Thị Anh Thư',
        email: 'anhthu@fourpoint.com',
        phone: '0904567890',
        password: hashedPassword,
        department: 'Buồng phòng',
        role: 'staff',
        jobTitle: 'Nhân viên buồng phòng',
        isOnline: false,
        isActive: true,
      },
      {
        name: 'Nguyễn Đình Khoa',
        email: 'dinhkhoa@fourpoint.com',
        phone: '0905678901',
        password: hashedPassword,
        department: 'Kỹ thuật',
        role: 'staff',
        jobTitle: 'Kỹ thuật viên',
        isOnline: false,
        isActive: true,
      },
      {
        name: 'Trần Linh Đan',
        email: 'linhdan@fourpoint.com',
        phone: '0906789012',
        password: hashedPassword,
        department: 'Dịch vụ phòng',
        role: 'staff',
        jobTitle: 'Nhân viên dịch vụ phòng',
        isOnline: false,
        isActive: true,
      },
      // 2 Manager
      {
        name: 'Nguyễn Nhật Hạ',
        email: 'nhatha@fourpoint.com',
        phone: '0907890123',
        password: hashedPassword,
        department: 'Quản lý',
        role: 'manager',
        jobTitle: 'Quản lý bộ phận',
        isOnline: false,
        isActive: true,
      },
      {
        name: 'Phạm Xuân Thương',
        email: 'xuanthuong@fourpoint.com',
        phone: '0908901234',
        password: hashedPassword,
        department: 'Quản lý',
        role: 'manager',
        jobTitle: 'Quản lý tổng thể',
        isOnline: false,
        isActive: true,
      }
    ];

    // Tạo user mới
    const createdUsers = await User.insertMany(newUsers);
    console.log(`✅ Đã tạo ${createdUsers.length} user mới`);

    console.log('\n📧 Thông tin đăng nhập:');
    createdUsers.forEach(user => {
      console.log(`   ${user.email} | ${user.name} | ${user.role} | 123456`);
    });

    console.log('\n🎉 Reset user thành công!');
    
  } catch (error) {
    console.error('❌ Lỗi khi reset users:', error);
  } finally {
    await mongoose.disconnect();
  }
};

resetUsers();