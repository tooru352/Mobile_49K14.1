require('dotenv').config({ path: require('path').join(__dirname, '../../.env') });
const mongoose = require('mongoose');
const connectDB = require('./connection');

// Import tất cả models
const User = require('../models/User');
const Post = require('../models/Post');
const Task = require('../models/Task');
const Schedule = require('../models/Schedule');
const Notification = require('../models/Notification');
const Comment = require('../models/Comment');
const Conversation = require('../models/Conversation');
const Message = require('../models/Message');
const Call = require('../models/Call');

const cleanAllData = async () => {
  try {
    await connectDB();
    
    console.log('🧹 Bắt đầu xóa toàn bộ dữ liệu cũ...\n');

    // Xóa tất cả dữ liệu (trừ Users - sẽ xóa và tạo lại)
    const models = [
      { name: 'Posts', model: Post },
      { name: 'Tasks', model: Task },
      { name: 'Schedules', model: Schedule },
      { name: 'Notifications', model: Notification },
      { name: 'Comments', model: Comment },
      { name: 'Conversations', model: Conversation },
      { name: 'Messages', model: Message },
      { name: 'Calls', model: Call }
    ];

    // Xóa từng bảng
    for (const { name, model } of models) {
      try {
        const result = await model.deleteMany({});
        console.log(`🗑️  Đã xóa ${result.deletedCount} bản ghi từ ${name}`);
      } catch (error) {
        console.log(`❌ Lỗi khi xóa ${name}: ${error.message}`);
      }
    }

    console.log('\n✅ Đã xóa toàn bộ dữ liệu cũ!');
    console.log('📝 Chỉ còn lại 8 users mới tạo trong database');

    // Kiểm tra lại
    console.log('\n🔍 Kiểm tra lại dữ liệu còn lại:');
    const userCount = await User.countDocuments();
    console.log(`👥 Users: ${userCount} bản ghi`);

    let totalOther = 0;
    for (const { name, model } of models) {
      const count = await model.countDocuments();
      totalOther += count;
    }
    console.log(`📊 Các bảng khác: ${totalOther} bản ghi`);

  } catch (error) {
    console.error('❌ Lỗi khi xóa dữ liệu:', error);
  } finally {
    await mongoose.disconnect();
  }
};

cleanAllData();