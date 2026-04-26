require('dotenv').config({ path: require('path').join(__dirname, '../../.env') });
const mongoose = require('mongoose');
const connectDB = require('./connection');

// Import models
const User = require('../models/User');
const Post = require('../models/Post');
const Task = require('../models/Task');
const Schedule = require('../models/Schedule');
const Notification = require('../models/Notification');
const Comment = require('../models/Comment');
const Conversation = require('../models/Conversation');
const Message = require('../models/Message');

const seedFullData = async () => {
  try {
    await connectDB();
    console.log('🌱 Bắt đầu tạo dữ liệu mẫu...\n');

    // Lấy danh sách users hiện có
    const users = await User.find();
    if (users.length === 0) {
      console.log('❌ Không có user nào. Vui lòng chạy reset_users.js trước!');
      return;
    }

    const staff = users.filter(u => u.role === 'staff');
    const managers = users.filter(u => u.role === 'manager');
    
    console.log(`👥 Tìm thấy ${users.length} users (${staff.length} staff, ${managers.length} managers)\n`);

    // 1. TẠO POSTS
    console.log('📝 Tạo posts...');
    const posts = await Post.create([
      {
        author: managers[0]._id,
        title: 'Thông báo: Quy trình check-in mới',
        content: 'Từ tuần sau, chúng ta sẽ áp dụng quy trình check-in mới để tối ưu thời gian phục vụ khách. Mọi người vui lòng tham gia buổi đào tạo vào thứ 2 lúc 14:00.',
        audience: 'toan_khach_san',
        likes: [staff[0]._id, staff[1]._id, staff[2]._id],
        commentCount: 0
      },
      {
        author: managers[1]._id,
        title: 'Chúc mừng nhân viên xuất sắc tháng này',
        content: `Xin chúc mừng ${staff[0].name}, ${staff[1].name} và ${staff[2].name} đã hoàn thành xuất sắc công việc trong tháng vừa qua!`,
        audience: 'toan_khach_san',
        taggedUsers: [staff[0]._id, staff[1]._id, staff[2]._id],
        likes: [managers[0]._id, staff[3]._id, staff[4]._id, staff[5]._id],
        commentCount: 0
      },
      {
        author: staff[0]._id,
        content: 'Hôm nay làm việc vui vẻ! 😊',
        emotion: 'happy',
        audience: 'toan_khach_san',
        likes: [staff[1]._id, staff[2]._id],
        commentCount: 0
      }
    ]);
    console.log(`✅ Đã tạo ${posts.length} posts\n`);

    // 2. TẠO COMMENTS
    console.log('💬 Tạo comments...');
    const comments = await Comment.create([
      {
        post: posts[0]._id,
        author: staff[0]._id,
        content: 'Quy trình mới có áp dụng cho ca đêm không ạ?',
        likes: [managers[0]._id]
      },
      {
        post: posts[0]._id,
        author: managers[0]._id,
        content: 'Có áp dụng cho tất cả các ca nhé!',
        likes: []
      },
      {
        post: posts[1]._id,
        author: staff[0]._id,
        content: 'Cảm ơn quản lý! Sẽ cố gắng hơn nữa ạ!',
        likes: [managers[0]._id, managers[1]._id]
      },
      {
        post: posts[2]._id,
        author: staff[1]._id,
        content: 'Chúc bạn một ngày tốt lành!',
        likes: [staff[0]._id]
      }
    ]);
    
    // Cập nhật commentCount cho posts
    await Post.findByIdAndUpdate(posts[0]._id, { commentCount: 2 });
    await Post.findByIdAndUpdate(posts[1]._id, { commentCount: 1 });
    await Post.findByIdAndUpdate(posts[2]._id, { commentCount: 1 });
    
    console.log(`✅ Đã tạo ${comments.length} comments\n`);


    // 3. TẠO TASKS
    console.log('📋 Tạo tasks...');
    const now = new Date();
    const tasks = await Task.create([
      {
        title: 'Kiểm tra hệ thống điều hòa Phòng 302',
        description: 'Khách phản ánh điều hòa không mát. Cần kiểm tra và sửa chữa.',
        department: 'Kỹ thuật',
        assignee: staff[4]._id, // Nguyễn Đình Khoa
        createdBy: managers[0]._id,
        priority: 'Cao',
        status: 'in_progress',
        progress: 50,
        location: 'Phòng 302',
        deadline: new Date(now.getTime() + 4 * 60 * 60 * 1000) // 4 giờ
      },
      {
        title: 'Dọn phòng 405 cho khách mới',
        description: 'Khách check-out lúc 12:00, cần dọn dẹp và chuẩn bị cho khách mới lúc 14:00.',
        department: 'Buồng phòng',
        assignee: staff[1]._id, // Nguyễn Văn An
        createdBy: managers[1]._id,
        priority: 'Cao',
        status: 'pending',
        progress: 0,
        location: 'Phòng 405',
        deadline: new Date(now.getTime() + 2 * 60 * 60 * 1000) // 2 giờ
      },
      {
        title: 'Thay bóng đèn hành lang tầng 3',
        description: 'Một số bóng đèn hành lang tầng 3 đã hỏng, cần thay mới.',
        department: 'Kỹ thuật',
        assignee: staff[4]._id,
        createdBy: managers[0]._id,
        priority: 'Trung bình',
        status: 'pending',
        progress: 0,
        location: 'Hành lang tầng 3',
        deadline: new Date(now.getTime() + 24 * 60 * 60 * 1000) // 1 ngày
      },
      {
        title: 'Dọn phòng 201 - Đã hoàn thành',
        description: 'Dọn dẹp phòng 201 sau khi khách check-out.',
        department: 'Buồng phòng',
        assignee: staff[3]._id, // Đoàn Thị Anh Thư
        createdBy: managers[1]._id,
        priority: 'Cao',
        status: 'completed',
        progress: 100,
        location: 'Phòng 201',
        deadline: new Date(now.getTime() - 2 * 60 * 60 * 1000),
        completedAt: new Date(now.getTime() - 3 * 60 * 60 * 1000),
        confirmedBy: managers[1]._id
      }
    ]);
    console.log(`✅ Đã tạo ${tasks.length} tasks\n`);

    // 4. TẠO SCHEDULE
    console.log('📅 Tạo schedule...');
    const getMonday = (d) => {
      const date = new Date(d);
      const day = date.getDay();
      const diff = date.getDate() - day + (day === 0 ? -6 : 1);
      return new Date(date.getFullYear(), date.getMonth(), diff, 0, 0, 0, 0);
    };

    const currentMonday = getMonday(now);
    const schedule = await Schedule.create({
      weekStart: currentMonday,
      createdBy: managers[0]._id,
      shifts: [
        { employee: staff[0]._id, days: ['M5', 'M5', 'A1', 'A1', 'E9', 'DO', 'DO'] },
        { employee: staff[1]._id, days: ['A1', 'A1', 'M5', 'E9', 'E9', 'DO', 'M5'] },
        { employee: staff[2]._id, days: ['E9', 'M5', 'M5', 'A1', 'DO', 'A1', 'E9'] },
        { employee: staff[3]._id, days: ['DO', 'E9', 'A1', 'M5', 'M5', 'E9', 'A1'] },
        { employee: staff[4]._id, days: ['M5', 'DO', 'E9', 'E9', 'A1', 'M5', 'DO'] },
        { employee: staff[5]._id, days: ['A1', 'M5', 'DO', 'M5', 'M5', 'A1', 'E9'] }
      ]
    });
    console.log('✅ Đã tạo schedule cho tuần này\n');


    // 5. TẠO NOTIFICATIONS
    console.log('🔔 Tạo notifications...');
    const notifications = await Notification.create([
      {
        recipient: staff[0]._id,
        sender: managers[0]._id,
        type: 'like_post',
        message: `${managers[0].name} đã thích bài viết của bạn`,
        refModel: 'Post',
        refId: posts[2]._id,
        isRead: false
      },
      {
        recipient: staff[4]._id,
        sender: managers[0]._id,
        type: 'task_assigned',
        message: `${managers[0].name} đã giao cho bạn công việc: "Kiểm tra hệ thống điều hòa Phòng 302"`,
        refModel: 'Task',
        refId: tasks[0]._id,
        isRead: false
      },
      {
        recipient: staff[1]._id,
        sender: managers[1]._id,
        type: 'task_assigned',
        message: `${managers[1].name} đã giao cho bạn công việc: "Dọn phòng 405 cho khách mới"`,
        refModel: 'Task',
        refId: tasks[1]._id,
        isRead: false
      },
      {
        recipient: managers[0]._id,
        sender: staff[0]._id,
        type: 'comment_post',
        message: `${staff[0].name} đã bình luận: "Quy trình mới có áp dụng cho ca đêm không ạ?"`,
        refModel: 'Post',
        refId: posts[0]._id,
        isRead: true
      },
      {
        recipient: staff[0]._id,
        sender: staff[1]._id,
        type: 'comment_post',
        message: `${staff[1].name} đã bình luận vào bài viết của bạn`,
        refModel: 'Post',
        refId: posts[2]._id,
        isRead: false
      }
    ]);
    console.log(`✅ Đã tạo ${notifications.length} notifications\n`);

    // 6. TẠO CONVERSATIONS & MESSAGES
    console.log('💭 Tạo conversations và messages...');
    
    // Conversation 1: Manager 0 và Staff 0
    const conv1 = await Conversation.create({
      participants: [managers[0]._id, staff[0]._id],
      isGroup: false
    });

    const msg1 = await Message.create([
      {
        conversation: conv1._id,
        sender: managers[0]._id,
        content: 'Chào bạn, bạn có thể tham gia buổi họp lúc 14:00 không?',
        type: 'text',
        readBy: [{ user: staff[0]._id, readAt: new Date() }]
      },
      {
        conversation: conv1._id,
        sender: staff[0]._id,
        content: 'Dạ được ạ, em sẽ có mặt đúng giờ!',
        type: 'text',
        readBy: [{ user: managers[0]._id, readAt: new Date() }]
      }
    ]);
    await Conversation.findByIdAndUpdate(conv1._id, { lastMessage: msg1[1]._id });

    // Conversation 2: Staff 0 và Staff 1
    const conv2 = await Conversation.create({
      participants: [staff[0]._id, staff[1]._id],
      isGroup: false
    });

    const msg2 = await Message.create([
      {
        conversation: conv2._id,
        sender: staff[0]._id,
        content: 'Hôm nay bạn làm ca nào?',
        type: 'text',
        readBy: [{ user: staff[1]._id, readAt: new Date() }]
      },
      {
        conversation: conv2._id,
        sender: staff[1]._id,
        content: 'Mình ca sáng, còn bạn?',
        type: 'text',
        readBy: []
      }
    ]);
    await Conversation.findByIdAndUpdate(conv2._id, { lastMessage: msg2[1]._id });

    // Conversation 3: Group chat
    const conv3 = await Conversation.create({
      participants: [managers[0]._id, staff[0]._id, staff[1]._id, staff[2]._id],
      isGroup: true,
      groupName: 'Nhóm Lễ tân',
      creatorId: managers[0]._id
    });

    const msg3 = await Message.create([
      {
        conversation: conv3._id,
        sender: managers[0]._id,
        content: 'Chào mọi người! Đây là nhóm chat của bộ phận lễ tân.',
        type: 'text',
        readBy: [
          { user: staff[0]._id, readAt: new Date() },
          { user: staff[1]._id, readAt: new Date() }
        ]
      },
      {
        conversation: conv3._id,
        sender: staff[0]._id,
        content: 'Chào quản lý và mọi người!',
        type: 'text',
        readBy: [{ user: managers[0]._id, readAt: new Date() }]
      }
    ]);
    await Conversation.findByIdAndUpdate(conv3._id, { lastMessage: msg3[1]._id });

    console.log('✅ Đã tạo 3 conversations với messages\n');

    // TỔNG KẾT
    console.log('🎉 Hoàn thành tạo dữ liệu mẫu!\n');
    console.log('📊 Tổng kết:');
    console.log(`   - ${users.length} users`);
    console.log(`   - ${posts.length} posts`);
    console.log(`   - ${comments.length} comments`);
    console.log(`   - ${tasks.length} tasks`);
    console.log(`   - 1 schedule`);
    console.log(`   - ${notifications.length} notifications`);
    console.log(`   - 3 conversations`);
    console.log(`   - ${msg1.length + msg2.length + msg3.length} messages`);

  } catch (error) {
    console.error('❌ Lỗi:', error);
  } finally {
    await mongoose.disconnect();
  }
};

seedFullData();
