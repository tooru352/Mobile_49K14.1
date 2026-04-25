require('dotenv').config();
const http = require('http');
const app = require('./app');
const connectDB = require('./database/connection');
const { initializeSocket } = require('./services/socket.service');

const PORT = process.env.PORT || 3000;

// Create HTTP server
const server = http.createServer(app);

// Initialize Socket.IO
initializeSocket(server);

connectDB().then(() => {
  server.listen(PORT, () => {
    console.log(`🚀 FourPoint Hotel API running on port ${PORT}`);
    console.log(`📖 Environment: ${process.env.NODE_ENV || 'development'}`);
  });
});
