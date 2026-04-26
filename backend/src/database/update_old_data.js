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

const updateOldData = async () => {
  try {
    await connectDB();
    
    console.log('🔄 Bắt đầu cập nhật dữ liệu cũ với users mới...\n');

    // Lấy danh sách 8 users mới
    const users = await User.find().sort({ createdAt: -1 });
    
    if (users.length === 0) {
      console.log('❌ Không tìm thấy user nào trong database!');
      return;
    }

    console.log(`✅ Tìm thấy ${users.length} users:`);
    users.forEach((u, i) => console.log(`   ${i + 1}. ${u.name} (${u.email}) - ${u.role}`));

    // Lấy ID của users để phân bổ ngẫu nhiên
    const userIds = users.map(u => u._id);
    const staffIds = users.filter(u => u.role === 'staff').map(u => u._id);
    const managerIds = users.filter(u => u.role === 'manager').map(u => u._id);

    console.log(`\n📊 Có ${staffIds.length} staff và ${managerIds.length} manager\n`);

    // Hàm lấy random user ID
    const getRandomUserId = () => userIds[Math.floor(Math.random() * userIds.length)];
    const getRandomStaffId = () => staffIds.length > 0 ? staffIds[Math.floor(Math.random() * staffIds.length)] : getRandomUserId();
    const getRandomManagerId = () => managerIds.length > 0 ? managerIds[Math.floor(Math.random() * managerIds.length)] : getRandomUserId();

    // 1. Cập nhật Posts
    const posts = await Post.find();
    console.log(`📝 Cập nhật ${posts.length} posts...`);
    for (const post of posts) {
      post.author = getRandomUserId();
      // Cập nhật likes và taggedUsers
      if (post.likes && post.likes.length > 0) {
        post.likes = Array.from({ length: Math.min(post.likes.length, userIds.length) }, () => getRandomUserId());
      }
      if (post.taggedUsers && post.taggedUsers.length > 0) {
        post.taggedUsers = Array.from({ length: Math.min(post.taggedUsers.length, userIds.length) }, () => getRandomUserId());
      }
      await post.save();
    }

    // 2. Cập nhật Tasks
    const tasks = await Task.find();
    console.log(`📋 Cập nhật ${tasks.length} tasks...`);
    for (const task of tasks) {
      task.assignee = getRandomStaffId();
      task.createdBy = getRandomManagerId();
      if (task.confirmedBy) {
        task.confirmedBy = getRandomManagerId();
      }
      // Sửa status không hợp lệ
      const validStatuses = ['pending', 'in_progress', 'completed', 'cancelled'];
      if (!validStatuses.includes(task.status)) {
        task.status = 'pending';
      }
      // Sửa priority không hợp lệ
      const validPriorities = ['Thấp', 'Trung bình', 'Cao', 'Khẩn cấp'];
      if (!validPriorities.includes(task.priority)) {
        task.priority = 'Trung bình';
      }
      // Sửa department không hợp lệ
      const validDepartments = ['Buồng phòng', 'Lễ tân', 'Kỹ thuật', 'Dịch vụ phòng', 'Bảo vệ', 'Nhà hàng', 'An ninh', 'Khác'];
      if (!validDepartments.includes(task.department)) {
        task.department = 'Khác';
      }
      await task.save();
    }

    // 3. Cập nhật Schedules
    const schedules = await Schedule.find();
    console.log(`📅 Cập nhật ${schedules.length} schedules...`);
    for (const schedule of schedules) {
      schedule.createdBy = getRandomManagerId();
      // Cập nhật shifts với users mới
      if (schedule.shifts && schedule.shifts.length > 0) {
        schedule.shifts = users.slice(0, Math.min(users.length, schedule.shifts.length)).map((user, i) => ({
          employee: user._id,
          days: schedule.shifts[i]?.days || ['DO', 'DO', 'DO', 'DO', 'DO', 'DO', 'DO']
        }));
      }
      await schedule.save();
    }

    // 4. Cập nhật Notifications
    const notifications = await Notification.find();
    console.log(`🔔 Cập nhật ${notifications.length} notifications...`);
    for (const notif of notifications) {
      notif.recipient = getRandomUserId();
      if (notif.sender) {
        notif.sender = getRandomUserId();
      }
      await notif.save();
    }

    // 5. Cập nhật Comments
    const comments = await Comment.find();
    console.log(`💬 Cập nhật ${comments.length} comments...`);
    let deletedComments = 0;
    for (const comment of comments) {
      // Xóa comment không có content
      if (!comment.content || comment.content.trim() === '') {
        await Comment.deleteOne({ _id: comment._id });
        deletedComments++;
        continue;
      }
      comment.author = getRandomUserId();
      if (comment.likes && comment.likes.length > 0) {
        comment.likes = Array.from({ length: Math.min(comment.likes.length, userIds.length) }, () => getRandomUserId());
      }
      await comment.save();
    }
    if (deletedComments > 0) {
      console.log(`   ⚠️  Đã xóa ${deletedComments} comments không hợp lệ`);
    }

    // 6. Cập nhật Conversations
    const conversations = await Conversation.find();
    console.log(`💭 Cập nhật ${conversations.length} conversations...`);
    for (const conv of conversations) {
      if (conv.participants && conv.participants.length > 0) {
        // Lấy 2 users ngẫu nhiên cho mỗi conversation
        const participant1 = getRandomUserId();
        let participant2 = getRandomUserId();
        // Đảm bảo 2 participants khác nhau
        while (participant2.equals(participant1) && userIds.length > 1) {
          participant2 = getRandomUserId();
        }
        conv.participants = [participant1, participant2];
      }
      if (conv.lastMessage && conv.lastMessage.sender) {
        conv.lastMessage.sender = getRandomUserId();
      }
      await conv.save();
    }

    // 7. Cập nhật Messages
    const messages = await Message.find();
    console.log(`✉️ Cập nhật ${messages.length} messages...`);
    for (const msg of messages) {
      msg.sender = getRandomUserId();
      msg.receiver = getRandomUserId();
      await msg.save();
    }

    // 8. Cập nhật Calls
    const calls = await Call.find();
    console.log(`📞 Cập nhật ${calls.length} calls...`);
    for (const call of calls) {
      call.caller = getRandomUserId();
      call.receiver = getRandomUserId();
      await call.save();
    }

    console.log('\n✅ Đã cập nhật toàn bộ dữ liệu cũ với users mới!');
    console.log('🎉 Database đã sẵn sàng sử dụng với 8 users mới');

  } catch (error) {
    console.error('❌ Lỗi khi cập nhật dữ liệu:', error);
  } finally {
    await mongoose.disconnect();
  }
};

updateOldData();