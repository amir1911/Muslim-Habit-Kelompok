import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/community/user_profile_model.dart';
import '../models/community/community_model.dart';
import '../models/community/community_post_model.dart';
import '../models/community/chat_message_model.dart';
import '../models/community/community_notification_model.dart';
import '../services/community_service.dart';

class CommunityProvider extends ChangeNotifier {
  final CommunityService _service;

  int _selectedTab = 0; // 0 = Teman, 1 = Komunitas
  bool _isLoading = true;

  List<UserProfileModel> _friends = [];
  List<CommunityModel> _allCommunities = [];
  List<CommunityModel> _joinedCommunities = [];
  List<UserProfileModel> _friendRequests = [];
  List<UserProfileModel> _recommendedFriends = [];
  List<CommunityNotificationModel> _notifications = [];

  Map<String, List<ChatMessageModel>> _chatCache = {};
  Map<String, List<CommunityPostModel>> _postsCache = {};

  CommunityProvider({CommunityService? service}) : _service = service ?? CommunityService() {
    init();
  }

  int get selectedTab => _selectedTab;
  bool get isLoading => _isLoading;
  UserProfileModel get currentUser => _service.currentUserProfile;

  List<UserProfileModel> get friends => _friends;
  List<CommunityModel> get allCommunities => _allCommunities;
  List<CommunityModel> get joinedCommunities => _joinedCommunities;
  List<UserProfileModel> get friendRequests => _friendRequests;
  List<UserProfileModel> get recommendedFriends => _recommendedFriends;
  List<CommunityNotificationModel> get notifications => _notifications;

  int get unreadNotificationCount => _notifications.where((n) => !n.isRead).length;
  int get friendsCount => _friends.length;
  int get joinedCommunitiesCount => _joinedCommunities.length;

  Future<void> init() async {
    _isLoading = true;
    notifyListeners();

    await _service.init();
    await refreshAll();

    _isLoading = false;
    notifyListeners();
  }

  Future<void> updateDisplayName(String name) async {
    await _service.updateDisplayName(name);
    notifyListeners();
  }

  Future<void> refreshAll() async {
    _friends = await _service.getFriends();
    _allCommunities = await _service.getAllCommunities();
    _joinedCommunities = await _service.getJoinedCommunities();
    _friendRequests = await _service.getFriendRequests();
    _recommendedFriends = await _service.getRecommendedFriends();
    _notifications = await _service.getNotifications();
    notifyListeners();
  }

  void switchTab(int index) {
    if (_selectedTab != index) {
      _selectedTab = index;
      notifyListeners();
    }
  }

  // ── Teman & Pertemanan ──
  Future<String?> acceptFriendRequest(UserProfileModel user) async {
    final error = await _runWrite(() => _service.acceptFriendRequest(user));
    await refreshAll();
    return error;
  }

  Future<String?> rejectFriendRequest(String userId) async {
    final error = await _runWrite(() => _service.rejectFriendRequest(userId));
    await refreshAll();
    return error;
  }

  /// Kirim permintaan pertemanan (atau terima, bila orang itu sudah meminta).
  Future<String?> addFriendFromRecommendation(UserProfileModel user) async {
    final error = await _runWrite(() => _service.addFriend(user));
    if (error == null) {
      _recommendedFriends.removeWhere((u) => u.userId == user.userId);
      _friends = await _service.getFriends();
      _friendRequests = await _service.getFriendRequests();
      notifyListeners();
    }
    return error;
  }

  /// Cari pengguna Muslim Habit lain berdasarkan nama.
  Future<List<UserProfileModel>> searchUsers(String query) => _service.searchUsers(query);

  List<UserProfileModel> searchFriends(String query) {
    if (query.trim().isEmpty) return _friends;
    final q = query.toLowerCase().trim();
    return _friends.where((f) {
      return f.displayName.toLowerCase().contains(q) || f.username.toLowerCase().contains(q);
    }).toList();
  }

  /// Jalankan aksi tulis ke Firestore. Mengembalikan pesan error yang bisa
  /// ditampilkan, atau `null` bila berhasil.
  Future<String?> _runWrite(Future<void> Function() action) async {
    try {
      await action();
      return null;
    } on StateError catch (e) {
      return e.message;
    } on FirebaseException catch (e) {
      debugPrint('[CommunityProvider] ${e.code}: ${e.message}');
      switch (e.code) {
        case 'permission-denied':
          return 'Akses ditolak server. Pastikan aturan Firestore komunitas sudah dipasang.';
        case 'unavailable':
          return 'Tidak ada koneksi internet. Coba lagi nanti.';
        default:
          return 'Gagal menyimpan ke server (${e.code}).';
      }
    } catch (e) {
      debugPrint('[CommunityProvider] $e');
      return 'Terjadi kesalahan. Silakan coba lagi.';
    }
  }

  Future<void> _reloadCommunities() async {
    _allCommunities = await _service.getAllCommunities();
    _joinedCommunities = await _service.getJoinedCommunities();
    notifyListeners();
  }

  // ── Komunitas ──
  Future<String?> joinCommunity(String communityId) async {
    final error = await _runWrite(() => _service.joinCommunity(communityId));
    await _reloadCommunities();
    return error;
  }

  Future<String?> leaveCommunity(String communityId) async {
    final error = await _runWrite(() => _service.leaveCommunity(communityId));
    await _reloadCommunities();
    return error;
  }

  Future<String?> createCommunity({
    required String name,
    required String description,
    required String category,
    required bool isPrivate,
    required String rules,
    String imageUrl = '',
    String coverUrl = '',
  }) async {
    final newComm = CommunityModel(
      communityId: 'comm_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      description: description,
      category: category,
      isPrivate: isPrivate,
      rules: rules,
      imageUrl: imageUrl,
      coverUrl: coverUrl,
      adminId: currentUser.userId,
      memberCount: 1,
      memberIds: [currentUser.userId],
      createdAt: DateTime.now(),
    );

    final error = await _runWrite(() => _service.createCommunity(newComm));
    if (error == null) {
      await refreshAll();
    }
    return error;
  }

  List<CommunityModel> searchCommunities(String query, {String? category}) {
    List<CommunityModel> list = _allCommunities;
    if (category != null && category != 'Semua' && category.isNotEmpty) {
      list = list.where((c) => c.category == category).toList();
    }
    if (query.trim().isNotEmpty) {
      final q = query.toLowerCase().trim();
      list = list.where((c) {
        return c.name.toLowerCase().contains(q) || c.description.toLowerCase().contains(q);
      }).toList();
    }
    return list;
  }

  Future<List<UserProfileModel>> getCommunityMembers(CommunityModel community) =>
      _service.getCommunityMembers(community);

  // ── Postingan Komunitas ──
  Future<List<CommunityPostModel>> getPostsForCommunity(String communityId) async {
    final posts = await _service.getPostsForCommunity(communityId);
    _postsCache[communityId] = posts;
    return posts;
  }

  Future<String?> createPost({
    required String communityId,
    required String content,
    String imageUrl = '',
  }) async {
    final newPost = CommunityPostModel(
      postId: 'post_${DateTime.now().millisecondsSinceEpoch}',
      communityId: communityId,
      userId: currentUser.userId,
      userName: currentUser.displayName,
      userPhoto: currentUser.photoUrl,
      content: content,
      imageUrl: imageUrl,
      likes: [],
      commentCount: 0,
      createdAt: DateTime.now(),
    );

    final error = await _runWrite(() => _service.addPost(newPost));
    await getPostsForCommunity(communityId);
    notifyListeners();
    return error;
  }

  Future<String?> toggleLikePost(String communityId, String postId) async {
    final error = await _runWrite(() => _service.toggleLikePost(postId));
    await getPostsForCommunity(communityId);
    notifyListeners();
    return error;
  }

  Future<List<CommunityCommentModel>> getCommentsForPost(String postId) async {
    return await _service.getCommentsForPost(postId);
  }

  Future<String?> addComment({
    required String communityId,
    required String postId,
    required String content,
  }) async {
    final comment = CommunityCommentModel(
      commentId: 'comment_${DateTime.now().millisecondsSinceEpoch}',
      postId: postId,
      userId: currentUser.userId,
      userName: currentUser.displayName,
      userPhoto: currentUser.photoUrl,
      content: content,
      createdAt: DateTime.now(),
    );

    final error = await _runWrite(() => _service.addComment(comment));
    await getPostsForCommunity(communityId);
    notifyListeners();
    return error;
  }

  // ── Chat Realtime ──
  StreamSubscription<List<ChatMessageModel>>? _chatSub;
  String? _listeningChatId;

  /// Dengarkan pesan baru secara realtime selama layar chat terbuka.
  void listenToChat(String otherUserId) {
    final chatId = _service.getChatId(otherUserId);
    if (_listeningChatId == chatId) return;
    _chatSub?.cancel();
    _listeningChatId = chatId;
    _chatSub = _service.watchMessages(chatId).listen(
      (messages) {
        _chatCache[chatId] = messages;
        notifyListeners();
      },
      onError: (Object e) => debugPrint('[CommunityProvider] Chat stream error: $e'),
    );
  }

  void stopListeningToChat() {
    _chatSub?.cancel();
    _chatSub = null;
    _listeningChatId = null;
  }

  @override
  void dispose() {
    _chatSub?.cancel();
    super.dispose();
  }

  List<ChatMessageModel> getCachedMessages(String otherUserId) {
    final chatId = _service.getChatId(otherUserId);
    return _chatCache[chatId] ?? [];
  }

  Future<List<ChatMessageModel>> loadMessages(String otherUserId) async {
    final chatId = _service.getChatId(otherUserId);
    final messages = await _service.getMessages(chatId);
    _chatCache[chatId] = messages;
    notifyListeners();
    return messages;
  }

  Future<String?> sendMessage({
    required String otherUserId,
    required String text,
    String imageUrl = '',
  }) async {
    if (text.trim().isEmpty && imageUrl.isEmpty) return null;
    final error = await _runWrite(() => _service.sendMessage(
          otherUserId: otherUserId,
          text: text.trim(),
          imageUrl: imageUrl,
        ));
    // Saat layar chat terbuka, stream realtime sudah memperbarui pesan.
    if (_listeningChatId != _service.getChatId(otherUserId)) {
      await loadMessages(otherUserId);
    }
    return error;
  }

  // ── Notifikasi ──
  Future<void> markAllNotificationsRead() async {
    await _runWrite(_service.markAllNotificationsRead);
    _notifications = await _service.getNotifications();
    notifyListeners();
  }
}
