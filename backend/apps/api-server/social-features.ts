/**
 * ORBIFON SOCIAL FEATURES MODULE
 * 
 * Implements:
 * - Real-time notifications
 * - ActivityPub federation
 * - Trending topics discovery
 * - User recommendations
 * - Hashtag search and indexing
 */

import { SupabaseClient } from '@supabase/supabase-js';
import crypto from 'crypto';

// ============================================================
// NOTIFICATION SYSTEM
// ============================================================

export interface Notification {
  id: string;
  user_id: string;
  actor_id: string;
  type: 'like' | 'comment' | 'follow' | 'mention' | 'share';
  content_id: string;
  content_type: 'post' | 'comment';
  is_read: boolean;
  created_at: string;
}

/**
 * Create a notification for a user
 */
export async function createNotification(
  supabase: SupabaseClient,
  userId: string,
  actorId: string,
  type: Notification['type'],
  contentId: string,
  contentType: Notification['content_type']
): Promise<Notification | null> {
  const { data, error } = await supabase
    .from('notifications')
    .insert({
      user_id: userId,
      actor_id: actorId,
      type,
      content_id: contentId,
      content_type: contentType,
      is_read: false,
    })
    .select()
    .single();

  if (error) {
    console.error('Failed to create notification:', error);
    return null;
  }

  return data;
}

/**
 * Get unread notifications for a user
 */
export async function getUnreadNotifications(
  supabase: SupabaseClient,
  userId: string,
  limit: number = 20
): Promise<Notification[]> {
  const { data, error } = await supabase
    .from('notifications')
    .select(
      `
      *,
      actor:actor_id (username, avatar_url)
    `
    )
    .eq('user_id', userId)
    .eq('is_read', false)
    .order('created_at', { ascending: false })
    .limit(limit);

  if (error) {
    console.error('Failed to fetch notifications:', error);
    return [];
  }

  return data || [];
}

/**
 * Mark notification as read
 */
export async function markNotificationAsRead(
  supabase: SupabaseClient,
  notificationId: string
): Promise<boolean> {
  const { error } = await supabase
    .from('notifications')
    .update({ is_read: true })
    .eq('id', notificationId);

  return !error;
}

// ============================================================
// ACTIVITYPUB FEDERATION
// ============================================================

export interface ActivityPubActor {
  '@context': string[];
  id: string;
  type: 'Person';
  name: string;
  preferredUsername: string;
  summary: string;
  icon: { type: 'Image'; url: string };
  image: { type: 'Image'; url: string };
  inbox: string;
  outbox: string;
  followers: string;
  following: string;
  publicKey: {
    id: string;
    owner: string;
    publicKeyPem: string;
  };
}

/**
 * Generate ActivityPub actor profile for a user
 */
export async function generateActivityPubActor(
  supabase: SupabaseClient,
  userId: string,
  instanceUrl: string
): Promise<ActivityPubActor | null> {
  const { data: profile, error } = await supabase
    .from('profiles')
    .select('*')
    .eq('id', userId)
    .single();

  if (error || !profile) {
    return null;
  }

  // Generate RSA keypair for signing (in production, store securely)
  const { publicKey, privateKey } = crypto.generateKeyPairSync('rsa', {
    modulusLength: 2048,
  });

  const publicKeyPem = crypto
    .createPublicKey(publicKey)
    .export({ type: 'spki', format: 'pem' })
    .toString();

  return {
    '@context': [
      'https://www.w3.org/ns/activitystreams',
      'https://w3id.org/security/v1',
    ],
    id: `${instanceUrl}/users/${profile.username}`,
    type: 'Person',
    name: profile.full_name || profile.username,
    preferredUsername: profile.username,
    summary: profile.bio || '',
    icon: {
      type: 'Image',
      url: profile.avatar_url || `${instanceUrl}/avatars/default.png`,
    },
    image: {
      type: 'Image',
      url: profile.avatar_url || `${instanceUrl}/avatars/default.png`,
    },
    inbox: `${instanceUrl}/users/${profile.username}/inbox`,
    outbox: `${instanceUrl}/users/${profile.username}/outbox`,
    followers: `${instanceUrl}/users/${profile.username}/followers`,
    following: `${instanceUrl}/users/${profile.username}/following`,
    publicKey: {
      id: `${instanceUrl}/users/${profile.username}#main-key`,
      owner: `${instanceUrl}/users/${profile.username}`,
      publicKeyPem,
    },
  };
}

/**
 * Convert Orbifon post to ActivityPub Note
 */
export function convertPostToActivityPubNote(
  post: any,
  instanceUrl: string
): any {
  return {
    '@context': 'https://www.w3.org/ns/activitystreams',
    id: `${instanceUrl}/posts/${post.id}`,
    type: 'Note',
    attributedTo: `${instanceUrl}/users/${post.author_id}`,
    content: post.content,
    published: post.created_at,
    inReplyTo: post.parent_id ? `${instanceUrl}/posts/${post.parent_id}` : null,
    url: `${instanceUrl}/posts/${post.id}`,
    likes: {
      type: 'Collection',
      totalItems: post.likes_count,
    },
    replies: {
      type: 'Collection',
      totalItems: post.comments_count,
    },
  };
}

// ============================================================
// TRENDING TOPICS & DISCOVERY
// ============================================================

export interface TrendingTopic {
  tag: string;
  volume: number;
  trend_direction: 'up' | 'down' | 'stable';
  last_24h_posts: number;
}

/**
 * Get trending hashtags for the last 24 hours
 */
export async function getTrendingTopics(
  supabase: SupabaseClient,
  limit: number = 20
): Promise<TrendingTopic[]> {
  const { data, error } = await supabase
    .rpc('get_trending_tags', { limit_count: limit });

  if (error) {
    console.error('Failed to fetch trending topics:', error);
    return [];
  }

  return data || [];
}

/**
 * Search posts by hashtag
 */
export async function searchByHashtag(
  supabase: SupabaseClient,
  hashtag: string,
  limit: number = 50
): Promise<any[]> {
  const { data, error } = await supabase
    .from('posts')
    .select(
      `
      *,
      profiles!author_id (username, avatar_url)
    `
    )
    .ilike('content', `%#${hashtag}%`)
    .order('created_at', { ascending: false })
    .limit(limit);

  if (error) {
    console.error('Failed to search hashtag:', error);
    return [];
  }

  return data || [];
}

// ============================================================
// USER RECOMMENDATIONS
// ============================================================

export interface UserRecommendation {
  user_id: string;
  username: string;
  avatar_url: string;
  bio: string;
  mutual_followers: number;
  recommendation_score: number;
}

/**
 * Get recommended users based on mutual followers and interests
 */
export async function getRecommendedUsers(
  supabase: SupabaseClient,
  userId: string,
  limit: number = 10
): Promise<UserRecommendation[]> {
  // Get users that followers of the current user also follow
  const { data, error } = await supabase.rpc('get_recommended_users', {
    current_user_id: userId,
    recommendation_limit: limit,
  });

  if (error) {
    console.error('Failed to fetch recommendations:', error);
    return [];
  }

  return data || [];
}

// ============================================================
// FEED GENERATION & OPTIMIZATION
// ============================================================

export interface FeedPost {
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
  is_followed_by_user: boolean;
}

/**
 * Generate chronological feed for a user
 * Includes posts from followed users and trending content
 */
export async function generateUserFeed(
  supabase: SupabaseClient,
  userId: string,
  offset: number = 0,
  limit: number = 50
): Promise<FeedPost[]> {
  // Get posts from followed users (chronological)
  const { data: followedPosts, error: followError } = await supabase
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
    .in(
      'author_id',
      // Get list of followed users
      (
        await supabase
          .from('follows')
          .select('following_id')
          .eq('follower_id', userId)
      ).data?.map((f: any) => f.following_id) || []
    )
    .order('created_at', { ascending: false })
    .range(offset, offset + limit - 1);

  if (followError) {
    console.error('Failed to fetch feed:', followError);
    return [];
  }

  // Transform to FeedPost format
  const feedPosts: FeedPost[] = (followedPosts || []).map((post: any) => ({
    id: post.id,
    author_id: post.author_id,
    author_username: post.profiles.username,
    author_avatar: post.profiles.avatar_url,
    content: post.content,
    media_urls: post.media_urls || [],
    likes_count: post.likes_count,
    comments_count: post.comments_count,
    created_at: post.created_at,
    is_liked_by_user: post.likes.some((l: any) => l.user_id === userId),
    is_followed_by_user: true, // Already filtered by followed users
  }));

  return feedPosts;
}

// ============================================================
// COMMENT & REPLY SYSTEM
// ============================================================

export interface Comment {
  id: string;
  user_id: string;
  post_id: string;
  parent_id: string | null;
  content: string;
  created_at: string;
  author_username: string;
  author_avatar: string;
  replies_count: number;
}

/**
 * Create a comment on a post
 */
export async function createComment(
  supabase: SupabaseClient,
  userId: string,
  postId: string,
  content: string,
  parentId?: string
): Promise<Comment | null> {
  const { data, error } = await supabase
    .from('comments')
    .insert({
      user_id: userId,
      post_id: postId,
      parent_id: parentId || null,
      content,
    })
    .select(
      `
      *,
      profiles!user_id (username, avatar_url)
    `
    )
    .single();

  if (error) {
    console.error('Failed to create comment:', error);
    return null;
  }

  // Notify post author
  if (!parentId) {
    const { data: post } = await supabase
      .from('posts')
      .select('author_id')
      .eq('id', postId)
      .single();

    if (post && post.author_id !== userId) {
      await createNotification(
        supabase,
        post.author_id,
        userId,
        'comment',
        postId,
        'post'
      );
    }
  }

  return {
    id: data.id,
    user_id: data.user_id,
    post_id: data.post_id,
    parent_id: data.parent_id,
    content: data.content,
    created_at: data.created_at,
    author_username: data.profiles.username,
    author_avatar: data.profiles.avatar_url,
    replies_count: 0,
  };
}

/**
 * Get replies to a comment
 */
export async function getCommentReplies(
  supabase: SupabaseClient,
  commentId: string,
  limit: number = 20
): Promise<Comment[]> {
  const { data, error } = await supabase
    .from('comments')
    .select(
      `
      *,
      profiles!user_id (username, avatar_url)
    `
    )
    .eq('parent_id', commentId)
    .order('created_at', { ascending: true })
    .limit(limit);

  if (error) {
    console.error('Failed to fetch replies:', error);
    return [];
  }

  return (data || []).map((c: any) => ({
    id: c.id,
    user_id: c.user_id,
    post_id: c.post_id,
    parent_id: c.parent_id,
    content: c.content,
    created_at: c.created_at,
    author_username: c.profiles.username,
    author_avatar: c.profiles.avatar_url,
    replies_count: 0,
  }));
}

// ============================================================
// SHARE & REPOST FUNCTIONALITY
// ============================================================

export interface Share {
  id: string;
  user_id: string;
  post_id: string;
  created_at: string;
}

/**
 * Share/repost a post
 */
export async function sharePost(
  supabase: SupabaseClient,
  userId: string,
  postId: string
): Promise<Share | null> {
  // Check if already shared
  const { data: existingShare } = await supabase
    .from('shares')
    .select('id')
    .eq('user_id', userId)
    .eq('post_id', postId)
    .single();

  if (existingShare) {
    return null; // Already shared
  }

  const { data, error } = await supabase
    .from('shares')
    .insert({
      user_id: userId,
      post_id: postId,
    })
    .select()
    .single();

  if (error) {
    console.error('Failed to share post:', error);
    return null;
  }

  // Notify post author
  const { data: post } = await supabase
    .from('posts')
    .select('author_id')
    .eq('id', postId)
    .single();

  if (post && post.author_id !== userId) {
    await createNotification(
      supabase,
      post.author_id,
      userId,
      'share',
      postId,
      'post'
    );
  }

  return data;
}

// ============================================================
// EXPORT FUNCTIONS
// ============================================================

export const socialFeatures = {
  createNotification,
  getUnreadNotifications,
  markNotificationAsRead,
  generateActivityPubActor,
  convertPostToActivityPubNote,
  getTrendingTopics,
  searchByHashtag,
  getRecommendedUsers,
  generateUserFeed,
  createComment,
  getCommentReplies,
  sharePost,
};
