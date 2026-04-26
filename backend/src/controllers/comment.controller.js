const Comment = require('../models/Comment');
const Post = require('../models/Post');
const Notification = require('../models/Notification');
const { uploadToCloudinary } = require('../middleware/upload.middleware');

// GET /api/posts/:postId/comments
const getComments = async (req, res, next) => {
  try {
    const userId = req.user._id.toString();

    const topLevel = await Comment.find({
      post: req.params.postId,
      parentComment: null,
      isDeleted: false,
    })
      .populate('author', 'name avatarUrl jobTitle')
      .sort({ createdAt: 1 });

    const addIsLiked = (comment) => {
      const obj = comment.toJSON ? comment.toJSON() : comment;
      obj.isLikedByMe = (obj.likes || []).some(id => id.toString() === userId);
      return obj;
    };

    const result = await Promise.all(
      topLevel.map(async (comment) => {
        const replies = await Comment.find({
          post: req.params.postId,
          parentComment: comment._id,
          isDeleted: false,
        })
          .populate('author', 'name avatarUrl jobTitle')
          .sort({ createdAt: 1 });

        const commentObj = addIsLiked(comment);
        commentObj.replies = replies.map(addIsLiked);
        return commentObj;
      })
    );

    res.json({ success: true, data: result });
  } catch (error) {
    next(error);
  }
};

// POST /api/posts/:postId/comments
const createComment = async (req, res, next) => {
  try {
    const { content, parentComment, imagePath } = req.body;
    let finalImagePath = null;
    
    // Xử lý ảnh: từ file upload hoặc từ URL đã upload
    if (req.file) {
      finalImagePath = await uploadToCloudinary(req.file.buffer, 'fourpoint/comments');
    } else if (imagePath) {
      finalImagePath = imagePath; // URL đã upload lên Cloudinary
    }

    // Phải có content hoặc ảnh
    if (!content && !finalImagePath) {
      return res.status(400).json({ success: false, message: 'Comment must have content or image' });
    }

    const post = await Post.findOne({ _id: req.params.postId, isDeleted: false });
    if (!post) {
      return res.status(404).json({ success: false, message: 'Post not found' });
    }

    const comment = await Comment.create({
      post: req.params.postId,
      author: req.user._id,
      content: content || '',
      imagePath: finalImagePath,
      parentComment: parentComment || null,
    });

    // Increment comment count on post
    await Post.findByIdAndUpdate(req.params.postId, { $inc: { commentCount: 1 } });

    // Notify post author
    if (post.author.toString() !== req.user._id.toString()) {
      const preview = content ? `"${content.substring(0, 50)}"` : '[hình ảnh]';
      await Notification.create({
        recipient: post.author,
        sender: req.user._id,
        type: 'comment_post',
        message: `${req.user.name} đã bình luận: ${preview}`,
        refModel: 'Post',
        refId: post._id,
      });
    }

    await comment.populate('author', 'name avatarUrl jobTitle');
    res.status(201).json({ success: true, data: comment });
  } catch (error) {
    next(error);
  }
};

// PATCH /api/posts/:postId/comments/:commentId
const updateComment = async (req, res, next) => {
  try {
    const comment = await Comment.findOne({
      _id: req.params.commentId,
      post: req.params.postId,
      isDeleted: false,
    });

    if (!comment) {
      return res.status(404).json({ success: false, message: 'Comment not found' });
    }

    if (comment.author.toString() !== req.user._id.toString()) {
      return res.status(403).json({ success: false, message: 'Not authorized' });
    }

    comment.content = req.body.content;
    await comment.save();
    await comment.populate('author', 'name avatarUrl jobTitle');

    res.json({ success: true, data: comment });
  } catch (error) {
    next(error);
  }
};

// DELETE /api/posts/:postId/comments/:commentId
const deleteComment = async (req, res, next) => {
  try {
    const comment = await Comment.findOne({
      _id: req.params.commentId,
      post: req.params.postId,
      isDeleted: false,
    });

    if (!comment) {
      return res.status(404).json({ success: false, message: 'Comment not found' });
    }

    const userId = req.user._id.toString();
    const isCommentAuthor = comment.author.toString() === userId;
    const isAdmin = req.user.role === 'admin';

    // Lấy bài viết để kiểm tra tác giả bài viết
    const post = await Post.findById(req.params.postId);
    const isPostAuthor = post && post.author.toString() === userId;

    // Admin, tác giả comment, hoặc tác giả bài viết mới được xóa
    if (!isCommentAuthor && !isPostAuthor && !isAdmin) {
      return res.status(403).json({ success: false, message: 'Không có quyền xóa bình luận này' });
    }

    comment.isDeleted = true;
    await comment.save();

    await Post.findByIdAndUpdate(req.params.postId, { $inc: { commentCount: -1 } });

    res.json({ success: true, message: 'Comment deleted' });
  } catch (error) {
    next(error);
  }
};

// POST /api/posts/:postId/comments/:commentId/like
const toggleCommentLike = async (req, res, next) => {
  try {
    const comment = await Comment.findOne({
      _id: req.params.commentId,
      isDeleted: false,
    });

    if (!comment) {
      return res.status(404).json({ success: false, message: 'Comment not found' });
    }

    const userId = req.user._id;
    const alreadyLiked = comment.likes.some(id => id.toString() === userId.toString());

    if (alreadyLiked) {
      comment.likes.pull(userId);
    } else {
      comment.likes.push(userId);
      if (comment.author.toString() !== userId.toString()) {
        await Notification.create({
          recipient: comment.author,
          sender: userId,
          type: 'like_comment',
          message: `${req.user.name} đã thích bình luận của bạn`,
          refModel: 'Comment',
          refId: comment._id,
        });
      }
    }

    await comment.save();
    await comment.populate('likes', 'name avatarUrl jobTitle department');

    res.json({
      success: true,
      liked: !alreadyLiked,
      likeCount: comment.likes.length,
      likes: comment.likes,
    });
  } catch (error) {
    next(error);
  }
};

// GET /api/posts/:postId/comments/:commentId/likes
const getCommentLikes = async (req, res, next) => {
  try {
    const comment = await Comment.findOne({
      _id: req.params.commentId,
      isDeleted: false,
    }).populate('likes', 'name avatarUrl jobTitle department');

    if (!comment) {
      return res.status(404).json({ success: false, message: 'Comment not found' });
    }

    res.json({ success: true, data: comment.likes });
  } catch (error) {
    next(error);
  }
};

module.exports = { getComments, createComment, updateComment, deleteComment, toggleCommentLike, getCommentLikes };
