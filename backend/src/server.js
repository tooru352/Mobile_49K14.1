require('dotenv').config();
const http = require('http');
const app = require('./app');
const connectDB = require('./database/connection');
const { initializeSocket } = require('./services/socket.service');
const User = require('./models/User');

const PORT = process.env.PORT || 3000;

// Create HTTP server
const server = http.createServer(app);

// Initialize Socket.IO
initializeSocket(server);

connectDB().then(async () => {
  // Reset tất cả users về offline khi server start
  try {
    const result = await User.updateMany({}, { isOnline: false });
    console.log(`🔄 Reset ${result.modifiedCount} users to offline`);
  } catch (err) {
    console.error('❌ Error resetting users:', err);
  }
  
  server.listen(PORT, () => {
    console.log(`🚀 FourPoint Hotel API running on port ${PORT}`);
    console.log(`📖 Environment: ${process.env.NODE_ENV || 'development'}`);
  });
});
