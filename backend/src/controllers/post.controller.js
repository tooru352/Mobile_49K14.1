const Post = require('../models/Post');
const Notification = require('../models/Notification');
const { uploadToCloudinary } = require('../middleware/upload.middleware');

// GET /api/posts
const getPosts = async (req, res, next) => {
  try {
    const { search, page = 1, limit = 20 } = req.query;
    const userId = req.user._id.toString();

    // Phân quyền audience:
    // - toan_khach_san: tất cả xem được
    // - chi_minh_toi: chỉ người tạo xem được
    const filter = {
      isDeleted: false,
      $or: [
        { audience: 'toan_khach_san' },
        { audience: { $exists: false } },
        { audience: null },
        { author: req.user._id }, // luôn thấy bài của chính mình
      ],
    };

    if (search) {
      filter.$and = [{ $or: filter.$or }, { $or: [{ content: { $regex: search, $options: 'i' } }] }];
      delete filter.$or;
    }

    const skip = (page - 1) * limit;
    const [posts, total] = await Promise.all([
      Post.find(filter)
        .populate('author', 'name avatarUrl department jobTitle')
        .populate('taggedUsers', 'name')
        .populate({
          path: 'sharedFrom',
          select: 'content imagePath author createdAt sharedFrom audience',
          populate: [
            { path: 'author', select: 'name avatarUrl jobTitle' },
            {
              path: 'sharedFrom',
              select: 'content imagePath author createdAt',
              populate: { path: 'author', select: 'name avatarUrl jobTitle' },
            },
          ],
        })
        .sort({ createdAt: -1 })
        .skip(skip)
        .limit(Number(limit)),
      Post.countDocuments(filter),
    ]);

    // Thêm isLikedByMe + resolve bài gốc thực sự khi share chain
    const postsWithMeta = posts.map(p => {
      const obj = p.toJSON();
      obj.isLikedByMe = (p.likes || []).some(id => id.toString() === userId);
      // Nếu sharedFrom cũng là bài share → lấy bài gốc thực sự
      if (obj.sharedFrom && obj.sharedFrom.sharedFrom) {
        obj.sharedFrom = obj.sharedFrom.sharedFrom;
      }
      return obj;
    });

    res.json({
      success: true,
      data: postsWithMeta,
      pagination: { total, page: Number(page), limit: Number(limit), pages: Math.ceil(total / limit) },
    });
  } catch (error) {
    console.error('getPosts ERROR:', error.message, '\n', error.stack);
    next(error);
  }
};

// GET /api/posts/:id
const getPostById = async (req, res, next) => {
  try {
    const post = await Post.findOne({ _id: req.params.id, isDeleted: false })
      .populate('author', 'name avatarUrl department jobTitle')
      .populate('taggedUsers', 'name')
      .populate('sharedFrom');

    if (!post) {
      return res.status(404).json({ success: false, message: 'Post not found' });
    }
    res.json({ success: true, data: post });
  } catch (error) {
    next(error);
  }
};

// POST /api/posts
const createPost = async (req, res, next) => {
  try {
    const { title, content, emotion, audience, taggedUsers, sharedFrom, imagePath: bodyImagePath } = req.body;
    let imagePath = bodyImagePath || null;
    if (req.file) {
      imagePath = await uploadToCloudinary(req.file.buffer, 'fourpoint/posts');
    }

    // taggedUsers có thể là array hoặc JSON string — xử lý cả hai
    let parsedTaggedUsers = [];
    if (taggedUsers) {
      if (typeof taggedUsers === 'string') {
        try { parsedTaggedUsers = JSON.parse(taggedUsers); } catch { parsedTaggedUsers = []; }
      } else if (Array.isArray(taggedUsers)) {
        parsedTaggedUsers = taggedUsers;
      }
    }

    const post = await Post.create({
      author: req.user._id,
      title,
      content: content || '',
      imagePath,
      emotion: emotion || null,
      audience: audience || 'toan_khach_san',
      taggedUsers: parsedTaggedUsers,
      sharedFrom: sharedFrom || null,
    });

    // If sharing, increment share count trên bài được share trực tiếp
    // VÀ trên bài gốc (nếu bài được share là bài share trung gian)
    if (sharedFrom) {
      await Post.findByIdAndUpdate(sharedFrom, { $inc: { shareCount: 1 } });
      // Tìm bài gốc và tăng shareCount
      const originalPost = await Post.findById(sharedFrom);
      if (originalPost && originalPost.sharedFrom) {
        await Post.findByIdAndUpdate(originalPost.sharedFrom, { $inc: { shareCount: 1 } });
      }
    }

    // Notify tagged users
    if (parsedTaggedUsers.length > 0) {
      for (const userId of parsedTaggedUsers) {
        if (userId !== req.user._id.toString()) {
          await Notification.create({
            recipient: userId,
            sender: req.user._id,
            type: 'mention',
            message: `${req.user.name} đã nhắc đến bạn trong một bài viết`,
            refModel: 'Post',
            refId: post._id,
          });
        }
      }
    }

    await post.populate('author', 'name avatarUrl department jobTitle');
    res.status(201).json({ success: true, data: post });
  } catch (error) {
    next(error);
  }
};

// PATCH /api/posts/:id
const updatePost = async (req, res, next) => {
  try {
    const post = await Post.findOne({ _id: req.params.id, isDeleted: false });
    if (!post) {
      return res.status(404).json({ success: false, message: 'Post not found' });
    }

    if (post.author.toString() !== req.user._id.toString()) {
      return res.status(403).json({ success: false, message: 'Not authorized to edit this post' });
    }

    const { title, content, emotion, audience, taggedUsers } = req.body;
    if (title !== undefined) post.title = title;
    if (content !== undefined) post.content = content;
    if (emotion !== undefined) post.emotion = emotion;
    if (audience !== undefined) post.audience = audience;
    if (taggedUsers !== undefined) {
      if (typeof taggedUsers === 'string') {
        try { post.taggedUsers = JSON.parse(taggedUsers); } catch { post.taggedUsers = []; }
      } else if (Array.isArray(taggedUsers)) {
        post.taggedUsers = taggedUsers;
      }
    }
    if (req.file) post.imagePath = await uploadToCloudinary(req.file.buffer, 'fourpoint/posts');

    await post.save();
    await post.populate('author', 'name avatarUrl department jobTitle');

    res.json({ success: true, data: post });
  } catch (error) {
    next(error);
  }
};

// DELETE /api/posts/:id
const deletePost = async (req, res, next) => {
  try {
    const post = await Post.findOne({ _id: req.params.id, isDeleted: false });
    if (!post) {
      return res.status(404).json({ success: false, message: 'Post not found' });
    }

    if (post.author.toString() !== req.user._id.toString() && req.user.role === 'staff') {
      return res.status(403).json({ success: false, message: 'Not authorized to delete this post' });
    }
    post.isDeleted = true;
    await post.save();

    res.json({ success: true, message: 'Post deleted' });
  } catch (error) {
    next(error);
  }
};

// POST /api/posts/:id/like
const toggleLike = async (req, res, next) => {
  try {
    const post = await Post.findOne({ _id: req.params.id, isDeleted: false });
    if (!post) {
      return res.status(404).json({ success: false, message: 'Post not found' });
    }

    const userId = req.user._id;
    const alreadyLiked = post.likes.some(id => id.toString() === userId.toString());

    if (alreadyLiked) {
      post.likes.pull(userId);
    } else {
      post.likes.push(userId);
      // Notify post author
      if (post.author.toString() !== userId.toString()) {
        await Notification.create({
          recipient: post.author,
          sender: userId,
          type: 'like_post',
          message: `${req.user.name} đã thích bài viết của bạn`,
          refModel: 'Post',
          refId: post._id,
        });
      }
    }

    await post.save();

    // Populate danh sách likes với thông tin user mới nhất (bao gồm avatarUrl)
    await post.populate('likes', 'name avatarUrl jobTitle department');

    res.json({
      success: true,
      liked: !alreadyLiked,
      likeCount: post.likes.length,
      likes: post.likes, // trả về danh sách đầy đủ với avatar đồng bộ
    });
  } catch (error) {
    next(error);
  }
};

// GET /api/posts/:id/likes
const getPostLikes = async (req, res, next) => {
  try {
    const post = await Post.findById(req.params.id).populate('likes', 'name avatarUrl jobTitle department');
    if (!post) {
      return res.status(404).json({ success: false, message: 'Post not found' });
    }
    res.json({ success: true, data: post.likes });
  } catch (error) {
    next(error);
  }
};

module.exports = { getPosts, getPostById, createPost, updatePost, deletePost, toggleLike, getPostLikes };
