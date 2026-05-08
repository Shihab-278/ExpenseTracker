class TransportEntry {
  final DateTime date;
  final int morning;
  final int afternoon;
  final String note;

  TransportEntry({
    required this.date,
    required this.morning,
    required this.afternoon,
    this.note = '',
  });

  int get total => morning + afternoon;

  Map<String, dynamic> toJson() => {
        'morning': morning,
        'afternoon': afternoon,
        'note': note,
      };

  static TransportEntry fromJson(String dateStr, Map<String, dynamic> json) {
    return TransportEntry(
      date: DateTime.parse(dateStr),
      morning: (json['morning'] as num?)?.toInt() ?? 0,
      afternoon: (json['afternoon'] as num?)?.toInt() ?? 0,
      note: (json['note'] as String?) ?? '',
    );
  }

  TransportEntry copyWith({
    DateTime? date,
    int? morning,
    int? afternoon,
    String? note,
  }) {
    return TransportEntry(
      date: date ?? this.date,
      morning: morning ?? this.morning,
      afternoon: afternoon ?? this.afternoon,
      note: note ?? this.note,
    );
  }
}
