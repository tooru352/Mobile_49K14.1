require('dotenv').config({ path: require('path').join(__dirname, '../../.env') });
const User = require('../models/User');
const connectDB = require('./connection');

const resetOnline = async () => {
  await connectDB();

  // Reset tất cả users về offline
  const result = await User.updateMany({}, { isOnline: false });
  console.log(`✅ Reset ${result.modifiedCount} users to offline`);

  process.exit(0);
};

resetOnline().catch((err) => {
  console.error('❌ Error:', err);
  process.exit(1);
});
