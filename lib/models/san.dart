

class San {
  final int id;
  final String nameSan;
  final String diaChi;
  final String gioMoCua;
  final String chuThich;
  final String tienIch;
  final String rating;
  final String images;

  San({required this.id, required this.nameSan, required this.diaChi, required this.gioMoCua,
  required this.chuThich, required this.tienIch, required this.rating, required this.images
  });

  factory San.fromJson(Map<String, dynamic> json) {
    return San(
      id: json['id'],
      nameSan: json['nameSan'],
      diaChi: json['diaChi'],
      gioMoCua: json['gioMoCua'],
      chuThich: json['chuThich'],
      tienIch: json['tienIch'],
      rating: json['rating'],
      images: json['images'],
    );
  }
}
