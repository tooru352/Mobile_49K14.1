require('dotenv').config({ path: require('path').join(__dirname, '../../.env') });
const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');
const User = require('../models/User');
const connectDB = require('./connection');

const fixPasswords = async () => {
  await connectDB();

  const correctHash = await bcrypt.hash('123456', 12);
  console.log('Correct hash created');

  const result = await User.updateMany({}, { password: correctHash });
  console.log(`✅ Updated ${result.modifiedCount} users with correct password hash`);

  // Test một user
  const testUser = await User.findOne({ email: 'anhthu@fourpoint.com' }).select('+password');
  if (testUser) {
    const match = await testUser.comparePassword('123456');
    console.log('✅ Test login anhthu@fourpoint.com:', match ? 'SUCCESS' : 'FAILED');
  }

  await mongoose.disconnect();
};

fixPasswords().catch(err => {
  console.error('Error:', err.message);
  process.exit(1);
});