/**
 * POST CARD COMPONENT
 * Displays a single post with interactions
 */

import React, { useState } from 'react';
import { formatDistanceToNow } from 'date-fns';
import toast from 'react-hot-toast';
import { supabase } from '../lib/supabase';
import { useAuth } from '../hooks/useAuth';
import LikeButton from './LikeButton';
import CommentButton from './CommentButton';
import ShareButton from './ShareButton';

interface Post {
  id: string;
  author_id: string;
  author_username: string;
  author_avatar: string;
  content: string;
  media_urls: string[];
  likes_count: number;
  comments_count: number;
  created_at: string;
  is_liked_by_user: boolean;
}

interface PostCardProps {
  post: Post;
  onDeleted?: (postId: string) => void;
}

/**
 * PostCard Component
 */
export default function PostCard({ post, onDeleted }: PostCardProps) {
  const { user } = useAuth();
  const [isLiked, setIsLiked] = useState(post.is_liked_by_user);
  const [likesCount, setLikesCount] = useState(post.likes_count);
  const [showComments, setShowComments] = useState(false);

  // Handle like/unlike
  const handleLike = async () => {
    if (!user) return;

    try {
      if (isLiked) {
        // Unlike
        const { error } = await supabase
          .from('likes')
          .delete()
          .eq('post_id', post.id)
          .eq('user_id', user.id);

        if (error) throw error;

        setIsLiked(false);
        setLikesCount((prev) => prev - 1);
      } else {
        // Like
        const { error } = await supabase.from('likes').insert({
          post_id: post.id,
          user_id: user.id,
        });

        if (error) throw error;

        setIsLiked(true);
        setLikesCount((prev) => prev + 1);
      }
    } catch (error) {
      toast.error('Failed to update like');
    }
  };

  // Handle delete
  const handleDelete = async () => {
    if (user?.id !== post.author_id) return;

    if (!confirm('Are you sure you want to delete this post?')) return;

    try {
      const { error } = await supabase
        .from('posts')
        .delete()
        .eq('id', post.id)
        .eq('author_id', user.id);

      if (error) throw error;

      toast.success('Post deleted');
      onDeleted?.(post.id);
    } catch (error) {
      toast.error('Failed to delete post');
    }
  };

  return (
    <article className="bg-white rounded-lg shadow-sm border border-gray-200 p-4 hover:shadow-md transition-shadow">
      {/* Post Header */}
      <div className="flex items-center justify-between mb-3">
        <div className="flex items-center space-x-3">
          {/* Avatar */}
          <img
            src={post.author_avatar || '/avatars/default.png'}
            alt={post.author_username}
            className="w-10 h-10 rounded-full object-cover"
          />

          {/* Author Info */}
          <div>
            <a
              href={`/profile/${post.author_username}`}
              className="font-semibold text-gray-900 hover:underline"
            >
              {post.author_username}
            </a>
            <p className="text-xs text-gray-500">
              {formatDistanceToNow(new Date(post.created_at), { addSuffix: true })}
            </p>
          </div>
        </div>

        {/* Menu */}
        {user?.id === post.author_id && (
          <button
            onClick={handleDelete}
            className="text-gray-500 hover:text-red-600 text-sm font-medium"
          >
            Delete
          </button>
        )}
      </div>

      {/* Post Content */}
      <div className="mb-3">
        <p className="text-gray-900 whitespace-pre-wrap break-words">
          {post.content}
        </p>
      </div>

      {/* Media */}
      {post.media_urls && post.media_urls.length > 0 && (
        <div className="mb-3 grid grid-cols-2 gap-2">
          {post.media_urls.map((url, idx) => (
            <img
              key={idx}
              src={url}
              alt={`Post media ${idx + 1}`}
              className="rounded-lg object-cover w-full h-48"
            />
          ))}
        </div>
      )}

      {/* Engagement Stats */}
      <div className="flex items-center space-x-4 text-xs text-gray-500 mb-3 pb-3 border-b border-gray-200">
        <span>{likesCount} likes</span>
        <span>{post.comments_count} comments</span>
      </div>

      {/* Action Buttons */}
      <div className="flex items-center justify-around">
        <LikeButton
          isLiked={isLiked}
          count={likesCount}
          onClick={handleLike}
        />
        <CommentButton
          count={post.comments_count}
          onClick={() => setShowComments(!showComments)}
        />
        <ShareButton postId={post.id} />
      </div>

      {/* Comments Section */}
      {showComments && (
        <div className="mt-4 pt-4 border-t border-gray-200">
          {/* Comments will be rendered here */}
          <p className="text-sm text-gray-600">Comments section</p>
        </div>
      )}
    </article>
  );
}
