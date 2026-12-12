import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:muslim_habit/models/community/community_model.dart';
import 'package:muslim_habit/models/community/community_post_model.dart';
import 'package:muslim_habit/models/community/community_notification_model.dart';
import 'package:muslim_habit/models/community/user_profile_model.dart';
import 'package:muslim_habit/services/community_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeFirebaseFirestore db;
  late CommunityService ani;
  late CommunityService budi;

  CommunityModel newCommunity({bool isPrivate = false}) => CommunityModel(
        communityId: 'comm_test',
        name: 'Kajian Subuh',
        description: 'Belajar bersama setelah Subuh',
        category: 'Kajian',
        isPrivate: isPrivate,
        rules: 'Saling menghormati',
        adminId: 'siapa_saja',
        memberCount: 99,
        memberIds: const ['palsu'],
        createdAt: DateTime(2026, 12, 1),
      );

  CommunityPostModel newPost(String id) => CommunityPostModel(
        postId: id,
        communityId: 'comm_test',
        userId: 'siapa_saja',
        userName: 'Ani',
        userPhoto: '',
        content: 'Assalamualaikum',
        likes: const ['palsu'],
        commentCount: 7,
        createdAt: DateTime(2026, 12, 2),
      );

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      // Data contoh lama di perangkat harus dibuang.
      'community_list_v1': '[{"communityId":"comm_01","name":"Dummy"}]',
    });
    db = FakeFirebaseFirestore();
    ani = CommunityService(firestore: db, currentUid: () => 'uid_ani');
    budi = CommunityService(firestore: db, currentUid: () => 'uid_budi');
    await ani.init();
  });

  test('Tanpa data contoh: daftar komunitas awalnya kosong', () async {
    expect(await ani.getAllCommunities(), isEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('community_list_v1'), isNull);
  });

  test('Komunitas yang dibuat Ani terlihat oleh Budi, dengan Ani sebagai admin', () async {
    await ani.createCommunity(newCommunity());

    final seenByBudi = await budi.getAllCommunities();
    expect(seenByBudi, hasLength(1));
    expect(seenByBudi.first.adminId, 'uid_ani');
    expect(seenByBudi.first.memberIds, ['uid_ani']);
    expect(seenByBudi.first.memberCount, 1);
  });

  test('Bergabung dan keluar menjaga jumlah anggota tetap cocok', () async {
    await ani.createCommunity(newCommunity());

    await budi.joinCommunity('comm_test');
    await budi.joinCommunity('comm_test'); // dua kali tidak menghitung dobel
    var comm = (await budi.getAllCommunities()).first;
    expect(comm.memberIds, ['uid_ani', 'uid_budi']);
    expect(comm.memberCount, 2);
    expect(await budi.getJoinedCommunities(), hasLength(1));

    await budi.leaveCommunity('comm_test');
    comm = (await budi.getAllCommunities()).first;
    expect(comm.memberIds, ['uid_ani']);
    expect(comm.memberCount, 1);
  });

  test('Komunitas privat hanya terlihat oleh anggotanya', () async {
    await ani.createCommunity(newCommunity(isPrivate: true));
    expect(await ani.getAllCommunities(), hasLength(1));
    expect(await budi.getAllCommunities(), isEmpty);
  });

  test('Postingan, like, dan komentar tersimpan bersama untuk semua pengguna', () async {
    await ani.createCommunity(newCommunity());
    await ani.addPost(newPost('post_1'));

    var posts = await budi.getPostsForCommunity('comm_test');
    expect(posts, hasLength(1));
    expect(posts.first.userId, 'uid_ani');
    expect(posts.first.likes, isEmpty);
    expect(posts.first.commentCount, 0);

    await budi.toggleLikePost('post_1');
    await ani.toggleLikePost('post_1');
    posts = await ani.getPostsForCommunity('comm_test');
    expect(posts.first.likes, containsAll(['uid_ani', 'uid_budi']));

    await budi.toggleLikePost('post_1'); // batal suka
    posts = await ani.getPostsForCommunity('comm_test');
    expect(posts.first.likes, ['uid_ani']);

    await budi.addComment(CommunityCommentModel(
      commentId: 'c1',
      postId: 'post_1',
      userId: 'siapa_saja',
      userName: 'Budi',
      userPhoto: '',
      content: 'Waalaikumsalam',
      createdAt: DateTime(2026, 12, 3),
    ));
    final comments = await ani.getCommentsForPost('post_1');
    expect(comments, hasLength(1));
    expect(comments.first.userId, 'uid_budi');
    posts = await ani.getPostsForCommunity('comm_test');
    expect(posts.first.commentCount, 1);
  });

  test('Belum masuk akun: menulis ditolak dengan pesan yang jelas', () async {
    final guest = CommunityService(firestore: db, currentUid: () => null);
    expect(await guest.getAllCommunities(), isEmpty);
    expect(() => guest.createCommunity(newCommunity()), throwsStateError);
  });

  test('Daftar anggota memakai profil publik, admin di urutan pertama', () async {
    await budi.init();
    await ani.createCommunity(newCommunity());
    await budi.joinCommunity('comm_test');
    await db.collection('public_profiles').doc('uid_ani').set({'displayName': 'Ani'});
    await db.collection('public_profiles').doc('uid_budi').set({'displayName': 'Budi'});

    final comm = (await budi.getAllCommunities()).first;
    final members = await budi.getCommunityMembers(comm);
    expect(members.map((m) => m.displayName), ['Ani', 'Budi']);
  });

  group('Teman, chat, dan notifikasi', () {
    UserProfileModel profileOf(String uid, String name) =>
        UserProfileModel(userId: uid, username: name.toLowerCase(), displayName: name);

    setUp(() async {
      await db.collection('public_profiles').doc('uid_ani').set({
        'displayName': 'Ani', 'searchName': 'ani', 'updatedAt': DateTime(2026, 12, 1),
      });
      await db.collection('public_profiles').doc('uid_budi').set({
        'displayName': 'Budi Santoso', 'searchName': 'budi santoso', 'updatedAt': DateTime(2026, 12, 2),
      });
      await db.collection('public_profiles').doc('uid_cici').set({
        'displayName': 'Cici', 'searchName': 'cici', 'updatedAt': DateTime(2026, 12, 3),
      });
    });

    test('Tanpa data contoh: teman, permintaan, dan notifikasi awalnya kosong', () async {
      expect(await ani.getFriends(), isEmpty);
      expect(await ani.getFriendRequests(), isEmpty);
      expect(await ani.getNotifications(), isEmpty);
    });

    test('Permintaan pertemanan: dikirim, diterima, lalu keduanya berteman', () async {
      await ani.addFriend(profileOf('uid_budi', 'Budi Santoso'));

      expect(await ani.getFriends(), isEmpty); // belum diterima
      final requests = await budi.getFriendRequests();
      expect(requests.map((u) => u.displayName), ['Ani']);

      final notif = await budi.getNotifications();
      expect(notif.single.type, NotificationType.friendRequest);

      await budi.acceptFriendRequest(requests.single);
      expect((await ani.getFriends()).map((u) => u.displayName), ['Budi Santoso']);
      expect((await budi.getFriends()).map((u) => u.displayName), ['Ani']);
      expect(await budi.getFriendRequests(), isEmpty);
      expect((await ani.getNotifications()).single.type, NotificationType.friendAccepted);
    });

    test('Saling menambahkan langsung jadi teman, tanpa permintaan ganda', () async {
      await ani.addFriend(profileOf('uid_budi', 'Budi Santoso'));
      await budi.addFriend(profileOf('uid_ani', 'Ani'));

      expect((await ani.getFriends()).single.userId, 'uid_budi');
      expect((await db.collection('friend_requests').get()).docs, hasLength(1));
    });

    test('Menolak permintaan menghapusnya', () async {
      await ani.addFriend(profileOf('uid_budi', 'Budi Santoso'));
      await budi.rejectFriendRequest('uid_ani');
      expect(await budi.getFriendRequests(), isEmpty);
      expect(await ani.getFriends(), isEmpty);
    });

    test('Rekomendasi berisi pengguna nyata, tanpa diri sendiri dan yang sudah diajak', () async {
      await ani.addFriend(profileOf('uid_budi', 'Budi Santoso'));
      final rec = await ani.getRecommendedFriends();
      expect(rec.map((u) => u.userId), ['uid_cici']);
    });

    test('Cari pengguna berdasarkan awalan nama', () async {
      expect((await ani.searchUsers('Bu')).map((u) => u.displayName), ['Budi Santoso']);
      expect(await ani.searchUsers('ani'), isEmpty); // diri sendiri tidak ikut
      expect(await ani.searchUsers('zzz'), isEmpty);
    });

    test('Chat tersimpan bersama dan muncul realtime di pihak lain', () async {
      final chatId = ani.getChatId('uid_budi');
      expect(chatId, budi.getChatId('uid_ani'));

      final received = budi.watchMessages(chatId);
      await ani.sendMessage(otherUserId: 'uid_budi', text: 'Assalamualaikum');
      await budi.sendMessage(otherUserId: 'uid_ani', text: 'Waalaikumsalam');

      final messages = await budi.getMessages(chatId);
      expect(messages.map((m) => m.text), ['Assalamualaikum', 'Waalaikumsalam']);
      expect(messages.first.senderId, 'uid_ani');
      expect(
        received,
        emitsThrough(predicate<List<dynamic>>((l) => l.length == 2)),
      );

      final chat = await db.collection('chats').doc(chatId).get();
      expect(chat.data()?['lastMessage'], 'Waalaikumsalam');
      expect(chat.data()?['members'], ['uid_ani', 'uid_budi']);
    });

    test('Komentar memberi notifikasi ke penulis, lalu bisa ditandai dibaca', () async {
      await ani.createCommunity(newCommunity());
      await ani.addPost(newPost('post_n'));
      await budi.addComment(CommunityCommentModel(
        commentId: 'c_n',
        postId: 'post_n',
        userId: 'x',
        userName: 'Budi',
        userPhoto: '',
        content: 'MasyaAllah',
        createdAt: DateTime(2026, 12, 4),
      ));

      var notifs = await ani.getNotifications();
      final comment = notifs.where((n) => n.type == NotificationType.postComment);
      expect(comment.single.senderId, 'uid_budi');
      expect(notifs.any((n) => !n.isRead), isTrue);

      await ani.markAllNotificationsRead();
      notifs = await ani.getNotifications();
      expect(notifs.every((n) => n.isRead), isTrue);
    });

    test('Bergabung ke komunitas memberi notifikasi ke admin', () async {
      await ani.createCommunity(newCommunity());
      await budi.joinCommunity('comm_test');
      final notifs = await ani.getNotifications();
      expect(notifs.any((n) => n.type == NotificationType.communityJoined && n.senderId == 'uid_budi'),
          isTrue);
    });
  });
}
