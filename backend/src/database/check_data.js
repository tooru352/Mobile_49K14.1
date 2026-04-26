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

const checkAllData = async () => {
  try {
    await connectDB();
    
    console.log('🔍 Kiểm tra dữ liệu trong tất cả bảng:\n');

    // Kiểm tra từng bảng
    const models = [
      { name: 'Users', model: User },
      { name: 'Posts', model: Post },
      { name: 'Tasks', model: Task },
      { name: 'Schedules', model: Schedule },
      { name: 'Notifications', model: Notification },
      { name: 'Comments', model: Comment },
      { name: 'Conversations', model: Conversation },
      { name: 'Messages', model: Message },
      { name: 'Calls', model: Call }
    ];

    let totalRecords = 0;

    for (const { name, model } of models) {
      try {
        const count = await model.countDocuments();
        console.log(`📊 ${name}: ${count} bản ghi`);
        totalRecords += count;

        // Nếu có dữ liệu, hiển thị một vài mẫu
        if (count > 0) {
          const samples = await model.find().limit(3).select('name title email createdAt');
          samples.forEach((item, index) => {
            const displayField = item.name || item.title || item.email || item._id;
            console.log(`   ${index + 1}. ${displayField}`);
          });
          console.log('');
        }
      } catch (error) {
        console.log(`❌ Lỗi khi kiểm tra ${name}: ${error.message}`);
      }
    }

    console.log(`\n📈 Tổng cộng: ${totalRecords} bản ghi trong toàn bộ database`);
    
    if (totalRecords === 0) {
      console.log('✅ Database hoàn toàn trống (ngoại trừ Users đã tạo)');
    }

  } catch (error) {
    console.error('❌ Lỗi khi kiểm tra dữ liệu:', error);
  } finally {
    await mongoose.disconnect();
  }
};

checkAllData();