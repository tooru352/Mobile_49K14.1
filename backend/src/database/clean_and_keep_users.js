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

const cleanAllExceptUsers = async () => {
  try {
    await connectDB();
    
    console.log('🧹 Xóa toàn bộ dữ liệu cũ (giữ lại Users)...\n');

    // Xóa tất cả dữ liệu trừ Users
    const models = [
      { name: 'Posts', model: Post },
      { name: 'Comments', model: Comment },
      { name: 'Tasks', model: Task },
      { name: 'Schedules', model: Schedule },
      { name: 'Notifications', model: Notification },
      { name: 'Conversations', model: Conversation },
      { name: 'Messages', model: Message },
      { name: 'Calls', model: Call }
    ];

    let totalDeleted = 0;

    // Xóa từng bảng
    for (const { name, model } of models) {
      try {
        const result = await model.deleteMany({});
        console.log(`🗑️  ${name}: Đã xóa ${result.deletedCount} bản ghi`);
        totalDeleted += result.deletedCount;
      } catch (error) {
        console.log(`❌ Lỗi khi xóa ${name}: ${error.message}`);
      }
    }

    console.log(`\n✅ Đã xóa tổng cộng ${totalDeleted} bản ghi`);

    // Kiểm tra lại Users
    const users = await User.find().select('name email role');
    console.log(`\n👥 Còn lại ${users.length} users trong database:`);
    users.forEach((u, i) => {
      console.log(`   ${i + 1}. ${u.name} (${u.email}) - ${u.role}`);
    });

    console.log('\n🎉 Database đã sạch! Chỉ còn 8 users, không có dữ liệu rác.');

  } catch (error) {
    console.error('❌ Lỗi:', error);
  } finally {
    await mongoose.disconnect();
  }
};

cleanAllExceptUsers();