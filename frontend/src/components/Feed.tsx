/**
 * FEED COMPONENT
 * Displays chronological posts from followed users
 */

import React, { useState, useEffect, useCallback } from 'react';
import { useInfiniteQuery } from '@tanstack/react-query';
import { useInView } from 'react-intersection-observer';
import toast from 'react-hot-toast';
import { supabase } from '../lib/supabase';
import PostCard from './PostCard';
import CreatePostForm from './CreatePostForm';
import LoadingSpinner from './LoadingSpinner';

interface FeedPost {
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

/**
 * Feed Component
 */
export default function Feed() {
  const { ref, inView } = useInView();
  const [posts, setPosts] = useState<FeedPost[]>([]);

  // Fetch feed posts
  const {
    data,
    error,
    fetchNextPage,
    hasNextPage,
    isFetching,
    isFetchingNextPage,
    status,
  } = useInfiniteQuery({
    queryKey: ['feed'],
    queryFn: async ({ pageParam = 0 }) => {
      const { data, error } = await supabase
        .from('posts')
        .select(
          `
          id,
          author_id,
          content,
          media_urls,
          likes_count,
          comments_count,
          created_at,
          profiles!author_id (username, avatar_url),
          likes!inner (user_id)
        `
        )
        .order('created_at', { ascending: false })
        .range(pageParam, pageParam + 49);

      if (error) throw error;

      return data || [];
    },
    getNextPageParam: (lastPage, pages) =>
      lastPage.length === 50 ? pages.length * 50 : undefined,
    initialPageParam: 0,
  });

  // Combine pages into single array
  useEffect(() => {
    if (data?.pages) {
      const allPosts = data.pages.flat();
      setPosts(allPosts);
    }
  }, [data]);

  // Fetch next page when scrolling
  useEffect(() => {
    if (inView && hasNextPage && !isFetchingNextPage) {
      fetchNextPage();
    }
  }, [inView, hasNextPage, isFetchingNextPage, fetchNextPage]);

  // Handle post creation
  const handlePostCreated = useCallback(() => {
    // Refetch feed
    window.location.reload();
  }, []);

  // Handle post deletion
  const handlePostDeleted = useCallback((postId: string) => {
    setPosts((prev) => prev.filter((p) => p.id !== postId));
    toast.success('Post deleted');
  }, []);

  if (status === 'error') {
    return (
      <div className="flex items-center justify-center py-12">
        <div className="text-center">
          <p className="text-red-600 font-semibold">Failed to load feed</p>
          <p className="text-gray-600 text-sm mt-2">{error?.message}</p>
        </div>
      </div>
    );
  }

  return (
    <div className="max-w-2xl mx-auto">
      {/* Create Post Form */}
      <CreatePostForm onPostCreated={handlePostCreated} />

      {/* Posts Feed */}
      <div className="space-y-4 mt-6">
        {status === 'pending' ? (
          <LoadingSpinner />
        ) : posts.length === 0 ? (
          <div className="text-center py-12">
            <p className="text-gray-600">No posts yet. Follow users to see their posts!</p>
          </div>
        ) : (
          <>
            {posts.map((post) => (
              <PostCard
                key={post.id}
                post={post}
                onDeleted={handlePostDeleted}
              />
            ))}

            {/* Load More Indicator */}
            <div ref={ref} className="flex justify-center py-8">
              {isFetchingNextPage ? (
                <LoadingSpinner />
              ) : hasNextPage ? (
                <p className="text-gray-600">Scroll to load more</p>
              ) : (
                <p className="text-gray-500">No more posts</p>
              )}
            </div>
          </>
        )}
      </div>
    </div>
  );
}
