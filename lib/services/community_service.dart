import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/utils/firebase_guard.dart';
import '../models/community/user_profile_model.dart';
import '../models/community/community_model.dart';
import '../models/community/community_post_model.dart';
import '../models/community/chat_message_model.dart';
import '../models/community/community_notification_model.dart';

class CommunityService {
  /// [firestore] dan [currentUid] bisa diganti untuk test.
  CommunityService({FirebaseFirestore? firestore, String? Function()? currentUid})
      : _firestoreOverride = firestore,
        _uidOverride = currentUid;

  final FirebaseFirestore? _firestoreOverride;
  final String? Function()? _uidOverride;

  FirebaseFirestore get _db => _firestoreOverride ?? FirebaseFirestore.instance;
  String? get _uid => _uidOverride != null ? _uidOverride() : FirebaseGuard.currentUid;
  bool get _cloudReady => _firestoreOverride != null || FirebaseGuard.isReady;

  // Koleksi Firestore bersama untuk fitur komunitas
  static const String communitiesCollection = 'communities';
  static const String postsCollection = 'community_posts';
  static const String commentsCollection = 'community_comments';
  static const String publicProfilesCollection = 'public_profiles';

  CollectionReference<Map<String, dynamic>> get _communities =>
      _db.collection(communitiesCollection);
  CollectionReference<Map<String, dynamic>> get _posts => _db.collection(postsCollection);
  CollectionReference<Map<String, dynamic>> get _comments => _db.collection(commentsCollection);

  CollectionReference<Map<String, dynamic>> get _publicProfiles =>
      _db.collection(publicProfilesCollection);

  /// Simpan nama & foto pengguna ke profil publik, agar anggota lain bisa
  /// melihat siapa yang ada di komunitas. Email/telepon tidak ikut.
  Future<void> syncPublicProfile() async {
    final uid = _uid;
    if (uid == null || !_cloudReady) return;
    final profile = currentUserProfile;
    try {
      await _publicProfiles.doc(uid).set({
        'userId': uid,
        'displayName': profile.displayName,
        'photoUrl': profile.photoUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('[CommunityService] Gagal menyimpan profil publik: $e');
    }
  }

  /// Nama & foto anggota komunitas dari profil publik mereka.
  Future<List<UserProfileModel>> getCommunityMembers(CommunityModel community) async {
    if (!_cloudReady || _uid == null) return [];
    final members = <UserProfileModel>[];
    for (final uid in community.memberIds) {
      try {
        final doc = await _publicProfiles.doc(uid).get();
        final data = doc.data() ?? const <String, dynamic>{};
        members.add(UserProfileModel(
          userId: uid,
          username: (data['displayName'] as String? ?? 'pengguna').toLowerCase(),
          displayName: data['displayName'] as String? ?? 'Pengguna Muslim Habit',
          photoUrl: data['photoUrl'] as String? ?? '',
          bio: '',
          phoneOrEmail: '',
          isOnline: false,
          lastActive: DateTime.now(),
        ));
      } catch (e) {
        debugPrint('[CommunityService] Gagal memuat anggota $uid: $e');
      }
    }
    // Admin selalu di urutan pertama.
    members.sort((a, b) => (b.userId == community.adminId ? 1 : 0)
        .compareTo(a.userId == community.adminId ? 1 : 0));
    return members;
  }

  String _requireUid() {
    final uid = _uid;
    if (uid == null || !_cloudReady) {
      throw StateError('Silakan masuk ke akun terlebih dahulu.');
    }
    return uid;
  }

  static const String _prefKeyFriends = 'community_friends_v1';
  static const String _prefKeyCommunities = 'community_list_v1';
  static const String _prefKeyPosts = 'community_posts_v1';
  static const String _prefKeyComments = 'community_comments_v1';
  static const String _prefKeyChats = 'community_chats_v1';
  static const String _prefKeyNotifications = 'community_notifications_v1';
  static const String _prefKeyUserProfile = 'community_user_profile_v1';
  static const String _prefKeyFriendRequests = 'community_friend_requests_v1';

  UserProfileModel? _currentUserProfile;

  UserProfileModel get currentUserProfile {
    if (_currentUserProfile != null) return _currentUserProfile!;
    return _buildDefaultProfile(null);
  }

  /// Profil komunitas dari akun yang sedang masuk. Tanpa nama di Firebase
  /// (daftar dengan email), pakai nama & email yang disimpan saat login,
  /// bukan nama contoh.
  UserProfileModel _buildDefaultProfile(SharedPreferences? prefs) {
    final fbUser = FirebaseGuard.currentUser;
    final savedName = prefs?.getString('user_display_name') ?? '';
    final savedEmail = prefs?.getString('user_email_address') ?? '';
    final fbName = fbUser?.displayName ?? '';
    final displayName = fbName.isNotEmpty
        ? fbName
        : (savedName.isNotEmpty ? savedName : 'Sahabat Muslim');
    final email = (fbUser?.email?.isNotEmpty ?? false) ? fbUser!.email! : savedEmail;
    return UserProfileModel(
      userId: fbUser?.uid ?? 'my_user_001',
      username: displayName.toLowerCase().replaceAll(RegExp(r'\s+'), '_'),
      displayName: displayName,
      photoUrl: fbUser?.photoURL ?? '',
      bio: 'Istiqomah dalam ibadah dan kebaikan 🌿',
      phoneOrEmail: email,
      isOnline: true,
      lastActive: DateTime.now(),
    );
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final profileStr = prefs.getString(_prefKeyUserProfile);
    if (profileStr != null) {
      try {
        _currentUserProfile = UserProfileModel.fromJson(jsonDecode(profileStr));
      } catch (_) {}
    }
    // Profil contoh lama ('Ahmad Santoso') atau milik akun lain dibuat ulang.
    final uid = _uid;
    if (_currentUserProfile?.displayName == 'Ahmad Santoso' ||
        (uid != null && _currentUserProfile?.userId != uid)) {
      _currentUserProfile = null;
    }
    if (_currentUserProfile == null) {
      _currentUserProfile = _buildDefaultProfile(prefs);
      await prefs.setString(_prefKeyUserProfile, jsonEncode(_currentUserProfile!.toJson()));
    }

    // Seed data default jika belum ada
    await _seedInitialDataIfNeeded(prefs);

    await syncPublicProfile();

    // Komunitas, postingan & komentar sekarang di Firestore: buang data contoh
    // lama yang pernah tersimpan di perangkat.
    for (final key in [_prefKeyCommunities, _prefKeyPosts, _prefKeyComments]) {
      await prefs.remove(key);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // 1. DATA TEMAN (FRIENDS)
  // ─────────────────────────────────────────────────────────────────────────────
  Future<List<UserProfileModel>> getFriends() async {
    final prefs = await SharedPreferences.getInstance();
    final dataStr = prefs.getString(_prefKeyFriends);
    if (dataStr != null) {
      try {
        final list = (jsonDecode(dataStr) as List<dynamic>)
            .map((e) => UserProfileModel.fromJson(e as Map<String, dynamic>))
            .toList();
        return list;
      } catch (e) {
        debugPrint('Error parsing local friends: $e');
      }
    }
    return _getDefaultFriends();
  }

  Future<void> addFriend(UserProfileModel user) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await getFriends();
    if (!current.any((f) => f.userId == user.userId)) {
      current.add(user);
      await prefs.setString(
        _prefKeyFriends,
        jsonEncode(current.map((e) => e.toJson()).toList()),
      );
    }
  }

  Future<List<UserProfileModel>> getRecommendedFriends() async {
    return [
      UserProfileModel(
        userId: 'rec_01',
        username: 'rama_dani',
        displayName: 'Rama Ramadhani',
        bio: 'Penuntut ilmu syari & penghafal Quran',
        phoneOrEmail: '0851627388639',
        lastActive: DateTime.now().subtract(const Duration(minutes: 15)),
      ),
      UserProfileModel(
        userId: 'rec_02',
        username: 'aji_haji',
        displayName: 'Aji (Haji)',
        bio: 'Alhamdulillah sudah menunaikan ibadah haji',
        phoneOrEmail: '081298471203',
        lastActive: DateTime.now().subtract(const Duration(hours: 1)),
      ),
      UserProfileModel(
        userId: 'rec_03',
        username: 'firaaa_s',
        displayName: 'Firaaa Salsabila',
        bio: 'Belajar istiqomah tahajud & dhuha',
        phoneOrEmail: '087819238475',
        lastActive: DateTime.now().subtract(const Duration(hours: 3)),
      ),
      UserProfileModel(
        userId: 'rec_04',
        username: 'bintang_al',
        displayName: 'Bintang Al-Fatih',
        bio: 'Keluarga pecinta masjid',
        phoneOrEmail: '085234918274',
        lastActive: DateTime.now().subtract(const Duration(minutes: 40)),
      ),
      UserProfileModel(
        userId: 'rec_05',
        username: 'maulana_adiatma_2',
        displayName: 'Maulana Adiatma',
        bio: 'Sahabat hijrah & tilawah',
        phoneOrEmail: '0851627388639',
        lastActive: DateTime.now().subtract(const Duration(minutes: 5)),
      ),
    ];
  }

  Future<List<UserProfileModel>> getFriendRequests() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_prefKeyFriendRequests);
    if (data != null) {
      try {
        return (jsonDecode(data) as List<dynamic>)
            .map((e) => UserProfileModel.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {}
    }
    return [
      UserProfileModel(
        userId: 'req_01',
        username: 'rama_dani',
        displayName: 'Rama Ramadhani',
        phoneOrEmail: '0851627388639',
        bio: 'Ingin berteman sesama pejuang subuh',
      ),
      UserProfileModel(
        userId: 'req_02',
        username: 'aji_haji',
        displayName: 'Aji (Haji)',
        phoneOrEmail: '081298471203',
        bio: 'Menjalin silaturahmi ukhuwah Islamiyah',
      ),
      UserProfileModel(
        userId: 'req_03',
        username: 'firaaa_s',
        displayName: 'Firaaa Salsabila',
        phoneOrEmail: '087819238475',
        bio: 'Saling mengingatkan dalam kebaikan',
      ),
    ];
  }

  Future<void> acceptFriendRequest(UserProfileModel user) async {
    final prefs = await SharedPreferences.getInstance();
    final requests = await getFriendRequests();
    requests.removeWhere((r) => r.userId == user.userId);
    await prefs.setString(
      _prefKeyFriendRequests,
      jsonEncode(requests.map((e) => e.toJson()).toList()),
    );
    await addFriend(user);

    // Tambahkan notifikasi
    await addNotification(CommunityNotificationModel(
      notificationId: 'notif_${DateTime.now().millisecondsSinceEpoch}',
      receiverId: currentUserProfile.userId,
      type: NotificationType.friendAccepted,
      senderId: user.userId,
      senderName: user.displayName,
      senderPhoto: user.photoUrl,
      message: 'Kamu dan ${user.displayName} sekarang berteman.',
    ));
  }

  Future<void> rejectFriendRequest(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final requests = await getFriendRequests();
    requests.removeWhere((r) => r.userId == userId);
    await prefs.setString(
      _prefKeyFriendRequests,
      jsonEncode(requests.map((e) => e.toJson()).toList()),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // 2. DATA KOMUNITAS (COMMUNITIES)
  // ─────────────────────────────────────────────────────────────────────────────
  /// Semua komunitas publik, ditambah komunitas privat yang diikuti pengguna.
  Future<List<CommunityModel>> getAllCommunities() async {
    if (!_cloudReady || _uid == null) return [];
    final uid = _uid!;
    try {
      final snap = await _communities.orderBy('createdAt', descending: true).limit(200).get();
      return snap.docs
          .map((d) => CommunityModel.fromJson({...d.data(), 'communityId': d.id}))
          .where((c) => !c.isPrivate || c.memberIds.contains(uid))
          .toList();
    } catch (e) {
      debugPrint('[CommunityService] Gagal memuat komunitas: $e');
      return [];
    }
  }

  Future<List<CommunityModel>> getJoinedCommunities() async {
    final uid = _uid;
    if (uid == null) return [];
    final all = await getAllCommunities();
    return all.where((c) => c.memberIds.contains(uid)).toList();
  }

  Future<void> joinCommunity(String communityId) => _setMembership(communityId, join: true);

  Future<void> leaveCommunity(String communityId) => _setMembership(communityId, join: false);

  /// Ubah keanggotaan dalam transaksi, agar jumlah anggota selalu sama dengan
  /// daftar anggota walau banyak orang bergabung bersamaan.
  Future<void> _setMembership(String communityId, {required bool join}) async {
    final uid = _requireUid();
    final ref = _communities.doc(communityId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final members = List<String>.from(
        (snap.data()?['memberIds'] as List<dynamic>? ?? const []).map((e) => e.toString()),
      );
      final isMember = members.contains(uid);
      if (join == isMember) return;
      if (join) {
        members.add(uid);
      } else {
        members.remove(uid);
      }
      tx.update(ref, {'memberIds': members, 'memberCount': members.length});
    });
  }

  Future<void> createCommunity(CommunityModel community) async {
    final uid = _requireUid();
    final ref = community.communityId.isNotEmpty
        ? _communities.doc(community.communityId)
        : _communities.doc();
    final data = community.toJson()
      ..['communityId'] = ref.id
      ..['adminId'] = uid
      ..['memberIds'] = [uid]
      ..['memberCount'] = 1
      ..['createdAt'] = Timestamp.fromDate(community.createdAt);
    await ref.set(data);

    // Tambah notifikasi
    await addNotification(CommunityNotificationModel(
      notificationId: 'notif_${DateTime.now().millisecondsSinceEpoch}',
      receiverId: uid,
      type: NotificationType.communityJoined,
      senderId: uid,
      senderName: currentUserProfile.displayName,
      referenceId: ref.id,
      message: 'Komunitas "${community.name}" berhasil dibuat!',
    ));
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // 3. POSTINGAN & DISKUSI KOMUNITAS
  // ─────────────────────────────────────────────────────────────────────────────
  Future<List<CommunityPostModel>> getPostsForCommunity(String communityId) async {
    if (!_cloudReady || _uid == null) return [];
    try {
      // Tanpa orderBy di query agar tidak perlu composite index; urutkan di sini.
      final snap = await _posts.where('communityId', isEqualTo: communityId).get();
      return snap.docs
          .map((d) => CommunityPostModel.fromJson({...d.data(), 'postId': d.id}))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    } catch (e) {
      debugPrint('[CommunityService] Gagal memuat postingan: $e');
      return [];
    }
  }

  Future<void> addPost(CommunityPostModel post) async {
    final uid = _requireUid();
    final ref = post.postId.isNotEmpty ? _posts.doc(post.postId) : _posts.doc();
    final data = post.toJson()
      ..['postId'] = ref.id
      ..['userId'] = uid
      ..['likes'] = <String>[]
      ..['commentCount'] = 0
      ..['createdAt'] = Timestamp.fromDate(post.createdAt);
    await ref.set(data);
  }

  Future<void> toggleLikePost(String postId) async {
    final uid = _requireUid();
    final ref = _posts.doc(postId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return;
      final likes = (snap.data()?['likes'] as List<dynamic>? ?? const []).map((e) => e.toString());
      tx.update(ref, {
        'likes': likes.contains(uid)
            ? FieldValue.arrayRemove([uid])
            : FieldValue.arrayUnion([uid]),
      });
    });
  }

  Future<List<CommunityCommentModel>> getCommentsForPost(String postId) async {
    if (!_cloudReady || _uid == null) return [];
    try {
      final snap = await _comments.where('postId', isEqualTo: postId).get();
      return snap.docs
          .map((d) => CommunityCommentModel.fromJson({...d.data(), 'commentId': d.id}))
          .toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    } catch (e) {
      debugPrint('[CommunityService] Gagal memuat komentar: $e');
      return [];
    }
  }

  /// Simpan komentar dan naikkan jumlah komentar postingan dalam satu batch.
  Future<void> addComment(CommunityCommentModel comment) async {
    final uid = _requireUid();
    final ref = comment.commentId.isNotEmpty
        ? _comments.doc(comment.commentId)
        : _comments.doc();
    final data = comment.toJson()
      ..['commentId'] = ref.id
      ..['userId'] = uid
      ..['createdAt'] = Timestamp.fromDate(comment.createdAt);
    final batch = _db.batch()
      ..set(ref, data)
      ..update(_posts.doc(comment.postId), {'commentCount': FieldValue.increment(1)});
    await batch.commit();
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // 4. CHAT DENGAN TEMAN (MESSAGES)
  // ─────────────────────────────────────────────────────────────────────────────
  String getChatId(String otherUserId) {
    final myId = currentUserProfile.userId;
    final ids = [myId, otherUserId]..sort();
    return 'chat_${ids[0]}_${ids[1]}';
  }

  Future<List<ChatMessageModel>> getMessages(String chatId) async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'chat_messages_$chatId';
    final data = prefs.getString(key);
    if (data != null) {
      try {
        return (jsonDecode(data) as List<dynamic>)
            .map((e) => ChatMessageModel.fromJson(e as Map<String, dynamic>))
            .toList()
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      } catch (_) {}
    }
    return _getDefaultChatMessages(chatId);
  }

  Future<void> sendMessage({
    required String otherUserId,
    required String text,
    String imageUrl = '',
  }) async {
    final chatId = getChatId(otherUserId);
    final prefs = await SharedPreferences.getInstance();
    final key = 'chat_messages_$chatId';
    final messages = await getMessages(chatId);

    final newMsg = ChatMessageModel(
      messageId: 'msg_${DateTime.now().millisecondsSinceEpoch}',
      chatId: chatId,
      senderId: currentUserProfile.userId,
      senderName: currentUserProfile.displayName,
      senderPhoto: currentUserProfile.photoUrl,
      text: text,
      imageUrl: imageUrl,
      createdAt: DateTime.now(),
    );

    messages.add(newMsg);
    await prefs.setString(key, jsonEncode(messages.map((e) => e.toJson()).toList()));

    // Update percakapan terakhir
    await _updateConversation(
      chatId: chatId,
      otherUserId: otherUserId,
      lastMessage: text,
      time: DateTime.now(),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // 5. NOTIFIKASI
  // ─────────────────────────────────────────────────────────────────────────────
  Future<List<CommunityNotificationModel>> getNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_prefKeyNotifications);
    if (data != null) {
      try {
        return (jsonDecode(data) as List<dynamic>)
            .map((e) => CommunityNotificationModel.fromJson(e as Map<String, dynamic>))
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      } catch (_) {}
    }
    return _getDefaultNotifications();
  }

  Future<void> addNotification(CommunityNotificationModel notif) async {
    final prefs = await SharedPreferences.getInstance();
    final all = await getNotifications();
    all.insert(0, notif);
    await prefs.setString(_prefKeyNotifications, jsonEncode(all.map((e) => e.toJson()).toList()));
  }

  Future<void> markAllNotificationsRead() async {
    final prefs = await SharedPreferences.getInstance();
    final all = await getNotifications();
    final updated = all.map((n) => n.copyWith(isRead: true)).toList();
    await prefs.setString(_prefKeyNotifications, jsonEncode(updated.map((e) => e.toJson()).toList()));
  }

  // ─────────────────────────────────────────────────────────────────────────────
  // HELPER & DEFAULT SEED DATA (Sesuai Screenshot Figma)
  // ─────────────────────────────────────────────────────────────────────────────
  Future<void> _updateConversation({
    required String chatId,
    required String otherUserId,
    required String lastMessage,
    required DateTime time,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_prefKeyChats);
    List<ChatConversationModel> convs = [];
    if (data != null) {
      try {
        convs = (jsonDecode(data) as List<dynamic>)
            .map((e) => ChatConversationModel.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {}
    }

    final friends = await getFriends();
    final friend = friends.firstWhere(
      (f) => f.userId == otherUserId,
      orElse: () => UserProfileModel(userId: otherUserId, username: 'teman', displayName: 'Teman'),
    );

    final idx = convs.indexWhere((c) => c.chatId == chatId);
    final conv = ChatConversationModel(
      chatId: chatId,
      participants: [currentUserProfile.userId, otherUserId],
      lastMessage: lastMessage,
      lastMessageTime: time,
      otherUserId: otherUserId,
      otherUserName: friend.displayName,
      otherUserPhoto: friend.photoUrl,
      otherUserOnline: friend.isOnline,
    );

    if (idx != -1) {
      convs[idx] = conv;
    } else {
      convs.insert(0, conv);
    }

    await prefs.setString(_prefKeyChats, jsonEncode(convs.map((e) => e.toJson()).toList()));
  }

  Future<void> _seedInitialDataIfNeeded(SharedPreferences prefs) async {
    if (!prefs.containsKey(_prefKeyFriends)) {
      await prefs.setString(
        _prefKeyFriends,
        jsonEncode(_getDefaultFriends().map((e) => e.toJson()).toList()),
      );
    }
    if (!prefs.containsKey(_prefKeyNotifications)) {
      await prefs.setString(
        _prefKeyNotifications,
        jsonEncode(_getDefaultNotifications().map((e) => e.toJson()).toList()),
      );
    }
  }

  List<UserProfileModel> _getDefaultFriends() {
    return [
      UserProfileModel(
        userId: 'user_maulana',
        username: 'maulana_adiatma',
        displayName: 'Maulana Adiatma',
        bio: 'Hati yang senantiasa berdzikir adalah hati yang tenang 🌿',
        isOnline: false,
        lastActive: DateTime.now().subtract(const Duration(minutes: 5)),
      ),
      UserProfileModel(
        userId: 'user_fatimah',
        username: 'fatimah_dwi',
        displayName: 'Fatimah Dwi Fitri',
        bio: 'Semangat tilawah satu juz setiap hari 📖',
        isOnline: false,
        lastActive: DateTime.now().subtract(const Duration(hours: 5)),
      ),
      UserProfileModel(
        userId: 'user_alya',
        username: 'alya_fahira',
        displayName: 'Alya Fahira',
        bio: 'Menjaga sholat tepat waktu di awal waktu 🕌',
        isOnline: false,
        lastActive: DateTime.now().subtract(const Duration(minutes: 43)),
      ),
      UserProfileModel(
        userId: 'user_ikhsan',
        username: 'ikhsan_nur',
        displayName: 'Ikhsan Nur Saputra',
        bio: 'Semangat bangun tahajud demi ridho Ilahi ✨',
        isOnline: false,
        lastActive: DateTime.now().subtract(const Duration(hours: 2)),
      ),
      UserProfileModel(
        userId: 'user_bagus',
        username: 'bagus_harimurti',
        displayName: 'Bagus Harimurti',
        bio: 'Menebar kebaikan dan senyuman sedekah',
        isOnline: false,
        lastActive: DateTime.now().subtract(const Duration(minutes: 5)),
      ),
      UserProfileModel(
        userId: 'user_naila',
        username: 'naila_kirana',
        displayName: 'Naila Kirana',
        bio: 'Belajar istiqomah dan tawakkal',
        isOnline: false,
        lastActive: DateTime.now().subtract(const Duration(days: 1)),
      ),
      UserProfileModel(
        userId: 'user_hana',
        username: 'hana_rahayu',
        displayName: 'Hana Rahayu',
        bio: 'Alhamdulillah atas setiap nikmat yang ada',
        isOnline: true,
        lastActive: DateTime.now(),
      ),
      UserProfileModel(
        userId: 'user_rayyan',
        username: 'm_rayyan',
        displayName: 'M.Rayyan',
        bio: 'Pecinta majelis ilmu dan hadits',
        isOnline: false,
        lastActive: DateTime.now().subtract(const Duration(hours: 2)),
      ),
    ];
  }

  List<ChatMessageModel> _getDefaultChatMessages(String chatId) {
    final now = DateTime.now();
    return [
      ChatMessageModel(
        messageId: 'msg_01',
        chatId: chatId,
        senderId: 'user_maulana',
        senderName: 'Maulana Adiatma',
        text: 'Assalamu\'alaikum akhi! Bagaimana kabar ibadah dan harimu hari ini?',
        createdAt: now.subtract(const Duration(days: 1, hours: 2)),
      ),
      ChatMessageModel(
        messageId: 'msg_02',
        chatId: chatId,
        senderId: currentUserProfile.userId,
        senderName: currentUserProfile.displayName,
        text: 'Wa\'alaikumsalam. Saya ingin mencari ketenangan hari ini. Bisakah kamu merekomendasikan doa untuk menenangkan pikiran yang sedang gelisah?',
        createdAt: now.subtract(const Duration(days: 1, hours: 1, minutes: 40)),
      ),
      ChatMessageModel(
        messageId: 'msg_03',
        chatId: chatId,
        senderId: 'user_maulana',
        senderName: 'Maulana Adiatma',
        text: 'Tentu saudaraku, amalkan doa ini: “Allahumma inni a\'udzubika minal hammi wal hazan, wa a\'udzubika minal \'ajzi wal kasal...”. Sangat menyejukkan hati jika dibaca sesudah sholat fardhu.',
        createdAt: now.subtract(const Duration(days: 1, hours: 1, minutes: 35)),
      ),
      ChatMessageModel(
        messageId: 'msg_04',
        chatId: chatId,
        senderId: currentUserProfile.userId,
        senderName: currentUserProfile.displayName,
        text: 'Alhamdulillah, terima kasih banyak sarannya saudaraku. Sangat membantu sekali. Semoga Allah membalas dengan kebaikan melimpah.',
        createdAt: now.subtract(const Duration(minutes: 20)),
      ),
      ChatMessageModel(
        messageId: 'msg_05',
        chatId: chatId,
        senderId: 'user_maulana',
        senderName: 'Maulana Adiatma',
        text: 'Aamiin ya Rabbal \'Alamin. Sama-sama akhi, mari saling mendoakan dalam kebaikan ya! 🌿',
        createdAt: now.subtract(const Duration(minutes: 5)),
      ),
    ];
  }

  List<CommunityNotificationModel> _getDefaultNotifications() {
    return [
      CommunityNotificationModel(
        notificationId: 'notif_01',
        receiverId: currentUserProfile.userId,
        type: NotificationType.friendRequest,
        senderId: 'user_bagus',
        senderName: 'Bagus Harimurti',
        message: 'Bagus Harimurti mengirimkan permintaan pertemanan.',
        createdAt: DateTime.now().subtract(const Duration(minutes: 25)),
      ),
      CommunityNotificationModel(
        notificationId: 'notif_02',
        receiverId: currentUserProfile.userId,
        type: NotificationType.postComment,
        senderId: 'user_fatimah',
        senderName: 'Fatimah Dwi Fitri',
        referenceId: 'post_01',
        message: 'Fatimah Dwi Fitri mengomentari postinganmu di Komunitas Al-Qur\'an.',
        createdAt: DateTime.now().subtract(const Duration(hours: 1)),
      ),
      CommunityNotificationModel(
        notificationId: 'notif_03',
        receiverId: currentUserProfile.userId,
        type: NotificationType.communityJoined,
        senderId: 'comm_02',
        senderName: 'Ayo Dhuha',
        referenceId: 'comm_02',
        message: 'Kamu telah berhasil bergabung ke dalam komunitas "Ayo Dhuha".',
        createdAt: DateTime.now().subtract(const Duration(hours: 3)),
      ),
      CommunityNotificationModel(
        notificationId: 'notif_04',
        receiverId: currentUserProfile.userId,
        type: NotificationType.postLike,
        senderId: 'user_maulana',
        senderName: 'Maulana Adiatma',
        referenceId: 'post_01',
        message: 'Maulana Adiatma menyukai postingan tilawahmu.',
        createdAt: DateTime.now().subtract(const Duration(hours: 5)),
      ),
    ];
  }
}
