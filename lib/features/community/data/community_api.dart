import '../../../core/network/api_client.dart';

class CommunityGame {
  CommunityGame.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int,
      courtName = json['courtName'] as String? ?? 'Sân',
      address = json['address'] as String? ?? '',
      organizer = json['organizer'] as String? ?? '',
      date = json['date'] as String,
      start = json['start'] as String,
      end = json['end'] as String,
      field = json['field'] as String,
      capacity = json['capacity'] as int,
      guests = json['guestCount'] as int,
      note = json['note'] as String,
      open = json['open'] as bool,
      closed = json['closed'] as bool,
      host = json['host'] as bool,
      joined = json['joined'] as bool,
      minLevel = (json['minLevel'] as num?)?.toDouble(),
      maxLevel = (json['maxLevel'] as num?)?.toDouble(),
      splitBillEnabled = json['splitBillEnabled'] == true,
      costPerPlayer = (json['costPerPlayer'] as num?)?.toInt();

  final int id, capacity, guests;
  final String courtName, address, organizer, date, start, end, field, note;
  final bool open, closed, host, joined, splitBillEnabled;
  final double? minLevel, maxLevel;
  final int? costPerPlayer;
}

class CommunityGameMember {
  CommunityGameMember.fromJson(Map<String, dynamic> json)
    : userId = (json['userId'] as num).toInt(),
      fullName = json['fullName']?.toString() ?? 'Người chơi',
      skillLevel = (json['skillLevel'] as num?)?.toDouble(),
      paid = json['paid'] == true;

  final int userId;
  final String fullName;
  final double? skillLevel;
  final bool paid;
}

class CommunityApi {
  CommunityApi({ApiClient? client}) : _client = client ?? ApiClient.instance;

  static const pageSize = 20;
  static const _base = '/api/community';
  final ApiClient _client;

  Future<List<CommunityGame>> games({required bool mine, required int page}) =>
      _games({'mine': '$mine', 'page': '$page'});

  Future<List<CommunityGame>> gamesFiltered({
    required bool mine,
    required int page,
    double? minLevel,
    double? maxLevel,
  }) => _games({
    'mine': '$mine',
    'page': '$page',
    if (minLevel != null) 'minLevel': minLevel.toStringAsFixed(1),
    if (maxLevel != null) 'maxLevel': maxLevel.toStringAsFixed(1),
  });

  Future<List<CommunityGame>> availableGames() => _games({'available': 'true'});

  Future<CommunityGame> detail(int id) async =>
      _game(await _client.get('$_base/games/$id'));

  Future<List<CommunityGameMember>> members(int gameId) async {
    final data = await _client.get('$_base/games/$gameId/members') as List<dynamic>;
    return data
        .map((e) => CommunityGameMember.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<CommunityGameMember>> setMemberPaid(
    int gameId,
    int memberUserId,
    bool paid,
  ) async {
    final data = await _client.put(
      '$_base/games/$gameId/members/$memberUserId/paid',
      body: {'paid': paid},
    ) as List<dynamic>;
    return data
        .map((e) => CommunityGameMember.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<CommunityGame>> _games(Map<String, String> query) async {
    final data =
        await _client.get('$_base/games', query: query) as List<dynamic>;
    return data
        .map((entry) => CommunityGame.fromJson(entry as Map<String, dynamic>))
        .toList();
  }

  Future<CommunityGame?> forSlot(int slot) async {
    final data = await _client.get('$_base/booking-slots/$slot/game');
    return data == null ? null : _game(data);
  }

  Future<CommunityGame> create(int slot, int capacity, String note) async =>
      _game(
        await _client.post(
          '$_base/booking-slots/$slot/game',
          body: {'capacity': capacity, 'note': note},
        ),
      );

  Future<CommunityGame> createWithOptions(
    int slot,
    int capacity,
    String note, {
    double? minLevel,
    double? maxLevel,
    bool splitBillEnabled = false,
    int? costPerPlayer,
  }) async => _game(
    await _client.post(
      '$_base/booking-slots/$slot/game',
      body: {
        'capacity': capacity,
        'note': note,
        if (minLevel != null) 'minLevel': minLevel,
        if (maxLevel != null) 'maxLevel': maxLevel,
        'splitBillEnabled': splitBillEnabled,
        if (costPerPlayer != null) 'costPerPlayer': costPerPlayer,
      },
    ),
  );

  Future<CommunityGame> join(int id) async =>
      _game(await _client.put('$_base/games/$id/membership'));

  Future<CommunityGame> leave(int id) async =>
      _game(await _client.delete('$_base/games/$id/membership'));

  Future<CommunityGame> close(int id) async =>
      _game(await _client.put('$_base/games/$id/close'));

  CommunityGame _game(dynamic data) =>
      CommunityGame.fromJson(data as Map<String, dynamic>);
}
