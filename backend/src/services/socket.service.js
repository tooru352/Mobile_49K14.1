const socketIO = require('socket.io');
const jwt = require('jsonwebtoken');
const User = require('../models/User');

let io;
const userSockets = new Map(); // userId -> socketId mapping

const initializeSocket = (server) => {
  io = socketIO(server, {
    cors: {
      origin: '*',
      methods: ['GET', 'POST'],
    },
  });

  // Authentication middleware
  io.use(async (socket, next) => {
    try {
      const token = socket.handshake.auth.token || socket.handshake.headers.authorization?.replace('Bearer ', '');
      
      if (!token) {
        return next(new Error('Authentication error: No token provided'));
      }

      const decoded = jwt.verify(token, process.env.JWT_SECRET);
      const user = await User.findById(decoded.id).select('-password');
      
      if (!user) {
        return next(new Error('Authentication error: User not found'));
      }

      socket.userId = user._id.toString();
      socket.user = user;
      next();
    } catch (error) {
      next(new Error('Authentication error: Invalid token'));
    }
  });

  io.on('connection', (socket) => {
    console.log(`✅ User connected: ${socket.user.name} (${socket.userId})`);
    
    // Store user socket mapping
    userSockets.set(socket.userId, socket.id);
    
    // Join user's personal room
    socket.join(`user:${socket.userId}`);

    // Handle disconnect
    socket.on('disconnect', () => {
      console.log(`❌ User disconnected: ${socket.user.name} (${socket.userId})`);
      userSockets.delete(socket.userId);
    });

    // Ping-pong for connection health check
    socket.on('ping', () => {
      socket.emit('pong');
    });
  });

  console.log('🔌 Socket.IO initialized');
  return io;
};

// Send notification to specific user
const sendNotificationToUser = (userId, notification) => {
  if (!io) {
    console.error('Socket.IO not initialized');
    return;
  }

  const userIdStr = userId.toString();
  io.to(`user:${userIdStr}`).emit('notification', notification);
  console.log(`📨 Notification sent to user ${userIdStr}:`, notification.type);
};

// Send task assignment notification
const sendTaskAssignedNotification = (userId, taskData) => {
  if (!io) {
    console.error('Socket.IO not initialized');
    return;
  }

  const userIdStr = userId.toString();
  io.to(`user:${userIdStr}`).emit('task_assigned', taskData);
  console.log(`📋 Task assigned notification sent to user ${userIdStr}`);
};

// Send task update notification
const sendTaskUpdateNotification = (userId, taskData) => {
  if (!io) {
    console.error('Socket.IO not initialized');
    return;
  }

  const userIdStr = userId.toString();
  io.to(`user:${userIdStr}`).emit('task_updated', taskData);
  console.log(`🔄 Task updated notification sent to user ${userIdStr}`);
};

// Check if user is online
const isUserOnline = (userId) => {
  return userSockets.has(userId.toString());
};

// Get online users count
const getOnlineUsersCount = () => {
  return userSockets.size;
};

module.exports = {
  initializeSocket,
  sendNotificationToUser,
  sendTaskAssignedNotification,
  sendTaskUpdateNotification,
  isUserOnline,
  getOnlineUsersCount,
};
