require('dotenv').config({ path: require('path').join(__dirname, '../../.env') });
const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');
const User = require('../models/User');
const connectDB = require('./connection');

const createAdmin = async () => {
  await connectDB();

  const email = 'an@fourpoint.com';
  const existing = await User.findOne({ email });
  if (existing) {
    // Nếu đã tồn tại thì nâng role lên admin và mở khóa
    existing.role = 'admin';
    existing.isActive = true;
    await existing.save({ validateBeforeSave: false });
    console.log(`✅ Đã nâng tài khoản ${email} lên Admin`);
  } else {
    const hashed = await bcrypt.hash('admin123', 12);
    await User.create({
      name: 'Nguyễn Văn An',
      email,
      phone: '0900000000',
      password: hashed,
      role: 'admin',
      department: 'Quản lý',
      jobTitle: 'Admin',
      isActive: true,
    });
    console.log('✅ Tạo tài khoản Admin thành công!');
  }

  console.log('📧 Email   : an@fourpoint.com');
  console.log('🔑 Password: admin123');
  await mongoose.disconnect();
};

createAdmin().catch(err => {
  console.error('Lỗi:', err.message);
  process.exit(1);
});
