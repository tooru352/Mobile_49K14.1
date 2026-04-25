require('dotenv').config({ path: require('path').join(__dirname, '../../.env') });
const mongoose = require('mongoose');
const Conversation = require('../models/Conversation');
const connectDB = require('./connection');

const removeDuplicateConversations = async () => {
  await connectDB();

  console.log('🔍 Tìm kiếm conversations trùng lặp...');

  // Lấy tất cả conversations 1-1
  const conversations = await Conversation.find({ isGroup: false });

  const seen = new Map();
  const toDelete = [];

  for (const conv of conversations) {
    // Sắp xếp participants để tạo key duy nhất
    const key = conv.participants
      .map(p => p.toString())
      .sort()
      .join('-');

    if (seen.has(key)) {
      // Đã có conversation với cùng participants
      const existing = seen.get(key);
      
      // Giữ conversation có tin nhắn mới nhất
      if (conv.updatedAt > existing.updatedAt) {
        toDelete.push(existing._id);
        seen.set(key, conv);
      } else {
        toDelete.push(conv._id);
      }
    } else {
      seen.set(key, conv);
    }
  }

  if (toDelete.length > 0) {
    console.log(`🗑️  Xóa ${toDelete.length} conversations trùng lặp...`);
    await Conversation.deleteMany({ _id: { $in: toDelete } });
    console.log('✅ Đã xóa xong!');
  } else {
    console.log('✅ Không có conversations trùng lặp');
  }

  await mongoose.disconnect();
};

removeDuplicateConversations().catch((err) => {
  console.error('❌ Lỗi:', err);
  process.exit(1);
});
