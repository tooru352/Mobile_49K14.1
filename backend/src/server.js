require('dotenv').config();
const http = require('http');
const app = require('./app');
const connectDB = require('./database/connection');
const { Server } = require('socket.io');

const PORT = process.env.PORT || 3000;

// Tạo HTTP server
const server = http.createServer(app);

// Khởi tạo Socket.IO
const io = new Server(server, {
  cors: {
    origin: '*',
    methods: ['GET', 'POST'],
  },
});

// Socket.IO connection handler
io.on('connection', (socket) => {
  console.log('👤 User connected:', socket.id);

  // User join với userId
  socket.on('join', (userId) => {
    socket.join(`user:${userId}`);
    console.log(`✅ User ${userId} joined room`);
  });

  // ========== VOICE CALL SIGNALING ==========
  
  // Gọi điện
  socket.on('call_user', (data) => {
    console.log(`📞 Call from ${data.from} to ${data.to}`);
    io.to(`user:${data.to}`).emit('incoming_call', {
      callId: data.callId,
      from: data.from,
      userName: data.userName,
      offer: data.offer,
    });
  });

  // Chấp nhận cuộc gọi
  socket.on('accept_call', (data) => {
    console.log(`✅ Call accepted: ${data.callId}`);
    io.to(`user:${data.to}`).emit('call_accepted', {
      callId: data.callId,
      answer: data.answer,
    });
  });

  // Từ chối cuộc gọi
  socket.on('reject_call', (data) => {
    console.log(`❌ Call rejected: ${data.callId}`);
    io.to(`user:${data.to}`).emit('call_rejected', {
      callId: data.callId,
    });
  });

  // Kết thúc cuộc gọi
  socket.on('end_call', (data) => {
    console.log(`📴 Call ended: ${data.callId}`);
    io.to(`user:${data.to}`).emit('call_ended', {
      callId: data.callId,
    });
  });

  // ICE candidate
  socket.on('ice_candidate', (data) => {
    io.to(`user:${data.to}`).emit('ice_candidate', {
      callId: data.callId,
      candidate: data.candidate,
    });
  });

  // User rời khỏi room
  socket.on('disconnect', () => {
    console.log('👋 User disconnected:', socket.id);
  });
});

// Export io để sử dụng trong controllers
app.set('io', io);

connectDB().then(() => {
  server.listen(PORT, () => {
    console.log(`🚀 FourPoint Hotel API running on port ${PORT}`);
    console.log(`📖 Environment: ${process.env.NODE_ENV || 'development'}`);
    console.log(`🔌 Socket.IO enabled`);
  });
});
