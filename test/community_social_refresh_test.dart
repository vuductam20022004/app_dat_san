import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_dat_san_master/app/theme/app_theme.dart';
import 'package:app_dat_san_master/core/errors/api_exception.dart';
import 'package:app_dat_san_master/features/social/data/social_api.dart';
import 'package:app_dat_san_master/features/social/presentation/social_screen.dart';
import 'package:app_dat_san_master/features/social/presentation/direct_chat_screen.dart';
import 'package:app_dat_san_master/features/social/presentation/player_connection_sheet.dart';
import 'package:app_dat_san_master/features/community/data/group_api.dart';
import 'package:app_dat_san_master/features/community/presentation/group_directory.dart';
import 'package:app_dat_san_master/features/community/presentation/group_chat.dart';
import 'package:app_dat_san_master/features/community/presentation/group_members_screen.dart';
import 'package:app_dat_san_master/features/community/presentation/widgets/community_highlights.dart';

const group = CommunityGroup(
  id: 7,
  name: 'Pickleball cuối tuần',
  description: 'Cùng hẹn lịch chơi và chia sẻ kinh nghiệm.',
  region: 'Hà Nội',
  visibility: GroupVisibility.publicGroup,
  memberCount: 8,
  owner: false,
  joined: true,
  invited: false,
  canJoin: false,
);

class SocialFixture extends SocialApi {
  final people = <int, SocialContact>{
    2: const SocialContact(
      id: 2,
      name: 'Nguyễn Minh An',
      state: ContactState.none,
    ),
    3: const SocialContact(id: 3, name: 'Bình', state: ContactState.incoming),
  };
  final thread = <DirectMessage>[];
  final sends = <String>[];
  bool failFirst = false, deny = false;
  int calls = 0;
  @override
  Future<SocialContact> person(int id) async => people[id]!;
  @override
  Future<List<SocialContact>> search(String name, int page) async => [
    if (name.contains('An')) people[2]!,
  ];
  @override
  Future<List<SocialContact>> contacts(ContactState state, int page) async =>
      people.values.where((p) => p.state == state).toList();
  @override
  Future<List<SocialConversation>> conversations({int page = 0}) async => [
    if (thread.isNotEmpty)
      SocialConversation(
        contact: const SocialContact(
          id: 3,
          name: 'Bình',
          state: ContactState.friend,
        ),
        lastMessage: thread.last.body,
        lastSentAt: thread.last.sentAt,
        lastMine: thread.last.mine,
      ),
  ];
  @override
  Future<SocialContact> request(int id) async =>
      people[id] = SocialContact(
        id: id,
        name: people[id]!.name,
        state: ContactState.outgoing,
      );
  @override
  Future<SocialContact> accept(int id) async =>
      people[id] = SocialContact(
        id: id,
        name: people[id]!.name,
        state: ContactState.friend,
      );
  @override
  Future<void> dismiss(int id) async {
    people[id] = SocialContact(
      id: id,
      name: people[id]!.name,
      state: ContactState.none,
    );
  }

  @override
  Future<List<DirectMessage>> messages(
    int id, {
    int? after,
    int? before,
  }) async {
    calls++;
    if (deny) {
      throw const ApiException(statusCode: 403, message: 'Không còn quyền');
    }
    return thread
        .where(
          (m) =>
              (after == null || m.id > after) &&
              (before == null || m.id < before),
        )
        .toList();
  }

  @override
  Future<DirectMessage> send(int id, String clientId, String text) async {
    sends.add(clientId);
    if (sends.length == 1) {
      thread.add(
        DirectMessage(
          id: 1,
          mine: true,
          body: text,
          sentAt: DateTime.utc(2030),
        ),
      );
    }
    if (failFirst && sends.length == 1) {
      throw const ApiException(
        statusCode: 0,
        message: 'Chưa nhận được xác nhận gửi',
      );
    }
    return thread.first;
  }
}

class DelayedSearch extends SocialFixture {
  final pending = <String, Completer<List<SocialContact>>>{};
  @override
  Future<List<SocialContact>> search(String name, int page) =>
      (pending[name] ??= Completer<List<SocialContact>>()).future;
}

class GroupsFixture extends GroupApi {
  bool denied = false;
  final thread = <GroupMessage>[];
  @override
  Future<List<CommunityGroup>> groups(
    GroupScope scope, {
    String query = '',
    int page = 0,
  }) async => [group];
  @override
  Future<CommunityGroup> detail(int id) async => group;
  @override
  Future<List<GroupMember>> members(int id, {int page = 0}) async => [
    const GroupMember(1, 'Bạn', true, false, mine: true),
    const GroupMember(2, 'Nguyễn Minh An', false, false),
  ];
  @override
  Future<GroupMessagePage> messages(int id, {int? before, int? after}) async {
    if (denied) {
      throw const ApiException(statusCode: 403, message: 'Đã rời nhóm');
    }
    return GroupMessagePage(
      thread.where((m) => after == null || m.revision > after).toList(),
      thread.length,
      false,
    );
  }

  @override
  Future<GroupMessage> send(int id, String clientId, String body) async {
    final message = GroupMessage(
      id: thread.length + 1,
      revision: thread.length + 1,
      senderName: 'Bạn',
      mine: true,
      body: body,
      sentAt: DateTime.utc(2030),
      hidden: false,
    );
    thread.add(message);
    return message;
  }
}

final previewKey = GlobalKey();

Future<void> capturePreview(WidgetTester tester, String name) async {
  if (Platform.environment['DATSAN_CAPTURE_UI'] != '1') return;
  await tester.runAsync(() async {
    final boundary =
        previewKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final output = File('../.harness/community-social-20261224/$name.png');
    await output.parent.create(recursive: true);
    await output.writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

Future<void> mount(
  WidgetTester tester,
  Widget widget, {
  double width = 390,
}) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme:
          Platform.environment['DATSAN_CAPTURE_UI'] == '1'
              ? AppTheme.light.copyWith(
                filledButtonTheme: FilledButtonThemeData(
                  style: AppTheme.light.filledButtonTheme.style?.copyWith(
                    textStyle: const WidgetStatePropertyAll(
                      TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                outlinedButtonTheme: OutlinedButtonThemeData(
                  style: AppTheme.light.outlinedButtonTheme.style?.copyWith(
                    textStyle: const WidgetStatePropertyAll(
                      TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                textButtonTheme: TextButtonThemeData(
                  style: AppTheme.light.textButtonTheme.style?.copyWith(
                    textStyle: const WidgetStatePropertyAll(
                      TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              )
              : AppTheme.light,
      home: RepaintBoundary(key: previewKey, child: widget),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    if (Platform.environment['DATSAN_CAPTURE_UI'] != '1') return;
    final root = Platform.environment['FLUTTER_ROOT']!;
    final path = '$root/bin/cache/artifacts/material_fonts';
    final text =
        FontLoader('Roboto')
          ..addFont(
            File(
              '$path/roboto-regular.ttf',
            ).readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
          )
          ..addFont(
            File(
              '$path/roboto-bold.ttf',
            ).readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
          );
    final icons = FontLoader('MaterialIcons')..addFont(
      File(
        '$path/materialicons-regular.otf',
      ).readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
    );
    await text.load();
    await icons.load();
  });
  for (final width in [320.0, 1100.0]) {
    testWidgets(
      'home community entry and group cards fit $width px and have real actions',
      (tester) async {
        var opened = 0, discover = 0, friends = 0;
        await mount(
          tester,
          Scaffold(
            body: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: CommunityHighlights(
                  groups: const [group],
                  scope: GroupScope.mine,
                  onGroup: (_) => opened++,
                  onDiscover: () => discover++,
                  onFriends: () => friends++,
                ),
              ),
            ),
          ),
          width: width,
        );
        expect(find.text('Nhóm chat cộng đồng'), findsOneWidget);
        await capturePreview(tester, 'community-home-${width.toInt()}');
        await tester.tap(find.text('Khám phá nhóm'));
        await tester.tap(find.text('Tìm bạn chơi'));
        await tester.tap(find.text('Mở nhóm chat'));
        expect([opened, discover, friends], [1, 1, 1]);
        expect(tester.takeException(), isNull);
        await close(tester);
      },
    );
  }
  testWidgets('home community entry remains useful on error and empty data', (
    tester,
  ) async {
    var retried = 0;
    await mount(
      tester,
      Scaffold(
        body: CommunityHighlights(
          groups: const [],
          scope: GroupScope.discover,
          onGroup: (_) {},
          onDiscover: () {},
          onFriends: () {},
          error: 'Không tải được nhóm',
          onRetry: () => retried++,
        ),
      ),
    );
    expect(find.text('Nhóm chat cộng đồng'), findsOneWidget);
    await tester.tap(find.text('Thử lại'));
    expect(retried, 1);
    await close(tester);
  });
  testWidgets(
    'group directory shows clear metadata and chat action on narrow screens',
    (tester) async {
      await mount(
        tester,
        Scaffold(body: GroupDirectory(api: GroupsFixture())),
        width: 320,
      );
      expect(find.text('Tìm hội chơi, thêm niềm vui'), findsOneWidget);
      expect(find.text('8 thành viên'), findsOneWidget);
      expect(find.text('Mở nhóm chat'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await close(tester);
    },
  );
  testWidgets(
    'search invite accept and open private chat without an existing conversation',
    (tester) async {
      final api = SocialFixture();
      await mount(
        tester,
        SocialScreen(api: api, initialSection: SocialSection.search),
        width: 320,
      );
      await tester.enterText(find.byType(TextField), 'An');
      await tester.tap(find.byTooltip('Tìm kiếm'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Gửi lời mời'));
      await tester.pumpAndSettle();
      expect(find.text('Đã gửi lời mời'), findsOneWidget);
      await tester.ensureVisible(find.text('Lời mời'));
      await tester.tap(find.text('Lời mời'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Chấp nhận'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Bạn bè'));
      await tester.tap(find.text('Bạn bè'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Nhắn tin'));
      await tester.pumpAndSettle();
      expect(find.byType(DirectChatScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      await close(tester);
    },
  );
  testWidgets('slower old searches cannot replace results for the new name', (
    tester,
  ) async {
    final api = DelayedSearch();
    await mount(
      tester,
      SocialScreen(api: api, initialSection: SocialSection.search),
    );
    await tester.enterText(find.byType(TextField), 'An');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(find.byType(TextField), 'Anh');
    await tester.pump(const Duration(milliseconds: 400));
    api.pending['Anh']!.complete([
      const SocialContact(id: 4, name: 'Anh mới', state: ContactState.none),
    ]);
    await tester.pumpAndSettle();
    api.pending['An']!.complete([
      const SocialContact(id: 5, name: 'An cũ', state: ContactState.none),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('Anh mới'), findsOneWidget);
    expect(find.text('An cũ'), findsNothing);
    await close(tester);
  });

  testWidgets('inbox shows latest message and opens the right peer', (
    tester,
  ) async {
    final api =
        SocialFixture()
          ..thread.add(
            DirectMessage(
              id: 10,
              mine: false,
              body: 'Hẹn bạn ở sân nhé',
              sentAt: DateTime.now(),
            ),
          );
    await mount(tester, SocialScreen(api: api));
    expect(find.text('Hẹn bạn ở sân nhé'), findsOneWidget);
    await tester.tap(find.byTooltip('Nhắn tin'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<DirectChatScreen>(find.byType(DirectChatScreen)).contact.id,
      3,
    );
    await close(tester);
  });
  testWidgets(
    'a group member can invite a player and self has no connection button',
    (tester) async {
      final social = SocialFixture();
      await mount(
        tester,
        GroupMembersScreen(group: group, api: GroupsFixture(), social: social),
      );
      expect(find.byTooltip('Kết nối người chơi'), findsOneWidget);
      await tester.tap(find.byTooltip('Kết nối người chơi'));
      await tester.pumpAndSettle();
      expect(find.byType(PlayerConnectionSheet), findsOneWidget);
      await tester.tap(find.text('Gửi lời mời kết bạn'));
      await tester.pumpAndSettle();
      expect(social.people[2]!.state, ContactState.outgoing);
      expect(find.text('Hủy lời mời'), findsOneWidget);
      await close(tester);
    },
  );
  testWidgets(
    'lost send response retries the same UUID and receives a peer reply',
    (tester) async {
      final api = SocialFixture()..failFirst = true;
      await mount(
        tester,
        DirectChatScreen(
          contact: const SocialContact(
            id: 3,
            name: 'Bình',
            state: ContactState.friend,
          ),
          api: api,
        ),
      );
      await tester.enterText(find.byType(TextField), 'Chào Bình 👋');
      await tester.pump();
      await tester.tap(find.byTooltip('Gửi tin nhắn'));
      await tester.pumpAndSettle();
      expect(find.text('Chưa nhận được xác nhận gửi'), findsOneWidget);
      await tester.tap(find.byTooltip('Gửi tin nhắn'));
      await tester.pumpAndSettle();
      expect(api.sends[0], api.sends[1]);
      api.thread.add(
        DirectMessage(
          id: 2,
          mine: false,
          body: 'Chào An, cùng chơi nhé!',
          sentAt: DateTime.now(),
        ),
      );
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.text('Chào An, cùng chơi nhé!'), findsOneWidget);
      await close(tester);
    },
  );
  testWidgets(
    'private chat clears content and stops polling after access is lost',
    (tester) async {
      final api =
          SocialFixture()
            ..thread.add(
              DirectMessage(
                id: 1,
                mine: false,
                body: 'Tin riêng cần xóa khỏi state',
                sentAt: DateTime.now(),
              ),
            );
      await mount(
        tester,
        DirectChatScreen(
          contact: const SocialContact(
            id: 3,
            name: 'Bình',
            state: ContactState.friend,
          ),
          api: api,
        ),
      );
      api.deny = true;
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.text('Tin riêng cần xóa khỏi state'), findsNothing);
      expect(find.textContaining('quyền nhắn tin đã thay đổi'), findsOneWidget);
      final count = api.calls;
      await tester.pump(const Duration(seconds: 12));
      expect(api.calls, count);
      await close(tester);
    },
  );
  testWidgets(
    'group chat sends and receives replies and revokes content on access loss',
    (tester) async {
      final api = GroupsFixture();
      var lost = 0;
      await mount(
        tester,
        Scaffold(
          body: GroupChat(group: group, api: api, onAccessLost: () => lost++),
        ),
      );
      await tester.enterText(find.byType(TextField), 'Hẹn cả nhóm cuối tuần');
      await tester.pump();
      await tester.tap(find.byTooltip('Gửi tin nhắn nhóm'));
      await tester.pumpAndSettle();
      api.thread.add(
        GroupMessage(
          id: 2,
          revision: 2,
          senderName: 'Bình',
          mine: false,
          body: 'Mình tham gia nhé',
          sentAt: DateTime.now(),
          hidden: false,
        ),
      );
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(find.text('Mình tham gia nhé'), findsOneWidget);
      api.denied = true;
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      expect(lost, 1);
      expect(find.text('Mình tham gia nhé'), findsNothing);
      await close(tester);
    },
  );
}
