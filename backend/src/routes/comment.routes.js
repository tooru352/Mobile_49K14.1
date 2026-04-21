const express = require('express');
const router = express.Router({ mergeParams: true });
const {
  getComments, createComment, updateComment, deleteComment, toggleCommentLike,
} = require('../controllers/comment.controller');
const { protect } = require('../middleware/auth.middleware');

router.get('/:postId/comments', protect, getComments);
router.post('/:postId/comments', protect, createComment);
router.patch('/:postId/comments/:commentId', protect, updateComment);
router.delete('/:postId/comments/:commentId', protect, deleteComment);
router.post('/:postId/comments/:commentId/like', protect, toggleCommentLike);

module.exports = router;
