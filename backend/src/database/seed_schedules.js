require('dotenv').config({ path: require('path').join(__dirname, '../../.env') });
const mongoose = require('mongoose');
const User = require('../models/User');
const Schedule = require('../models/Schedule');
const connectDB = require('./connection');

const getMonday = (d) => {
  const date = new Date(d);
  const day = date.getDay();
  const diff = date.getDate() - day + (day === 0 ? -6 : 1);
  return new Date(date.getFullYear(), date.getMonth(), diff);
};

const patterns = [
  ['M5', 'M5', 'A1', 'A1', 'E9', 'DO', 'DO'],
  ['A1', 'A1', 'M5', 'E9', 'E9', 'DO', 'M5'],
  ['E9', 'M5', 'M5', 'A1', 'DO', 'A1', 'E9'],
  ['DO', 'E9', 'A1', 'M5', 'M5', 'E9', 'A1'],
  ['M5', 'DO', 'E9', 'E9', 'A1', 'M5', 'DO'],
  ['A1', 'M5', 'DO', 'M6SS', 'M5', 'A1', 'E9'],
  ['M6SS', 'A1', 'M5', 'DO', 'E9', 'M6SS', 'M5'],
  ['E9', 'E9', 'DO', 'M5', 'A1', 'M5', 'A1'],
  ['A1', 'DO', 'M6SS', 'E9', 'M5', 'DO', 'M5'],
  ['M5', 'A1', 'E9', 'DO', 'M6SS', 'A1', 'M5'],
];

const run = async () => {
  await connectDB();

  const allUsers = await User.find().sort({ name: 1 });
  // Chỉ lấy staff (không lấy manager/admin)
  const staffUsers = allUsers.filter(u => u.role === 'staff');
  const manager = allUsers.find(u => u.role === 'manager' || u.role === 'admin') || allUsers[0];

  if (staffUsers.length === 0) {
    console.error('❌ No staff users found.');
    process.exit(1);
  }

  console.log(`Found ${staffUsers.length} staff employees`);
  const currentMonday = getMonday(new Date());

  // Tạo lịch cho tuần hiện tại (i=0) và 4 tuần trước (i=1..4)
  for (let i = 0; i <= 4; i++) {
    const weekStart = new Date(currentMonday);
    weekStart.setDate(weekStart.getDate() - 7 * i);

    // Xóa lịch cũ nếu có
    await Schedule.findOneAndDelete({ weekStart });

    const shifts = staffUsers.map((emp, idx) => ({
      employee: emp._id,
      days: patterns[(idx + i * 3) % patterns.length],
    }));

    await Schedule.create({ weekStart, createdBy: manager._id, shifts });

    const label = i === 0 ? 'current week' : `${i} week(s) ago`;
    console.log(`✅ Created schedule for ${label} (${weekStart.toLocaleDateString('vi-VN')}) — ${staffUsers.length} staff`);
  }

  console.log('\n🎉 Done!');
  await mongoose.disconnect();
};

run().catch((err) => {
  console.error('Error:', err);
  process.exit(1);
});
