const express = require('express');
const router = express.Router({ mergeParams: true });
const {
  getComments, createComment, updateComment, deleteComment, toggleCommentLike, getCommentLikes,
} = require('../controllers/comment.controller');
const { protect } = require('../middleware/auth.middleware');
const upload = require('../middleware/upload.middleware');

router.get('/:postId/comments', protect, getComments);
router.post('/:postId/comments', protect, upload.single('image'), createComment);
router.patch('/:postId/comments/:commentId', protect, updateComment);
router.delete('/:postId/comments/:commentId', protect, deleteComment);
router.post('/:postId/comments/:commentId/like', protect, toggleCommentLike);
router.get('/:postId/comments/:commentId/likes', protect, getCommentLikes);

module.exports = router;
