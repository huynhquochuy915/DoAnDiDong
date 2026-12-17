/// Bảng NguoiDung: tài khoản đăng ký/đăng nhập
class NguoiDungModel {
  final int? id;
  final String ten, email, matKhauHash, ngayTao;
  final bool dangDangNhap;

  const NguoiDungModel({
    this.id,
    required this.ten,
    required this.email,
    required this.matKhauHash,
    required this.ngayTao,
    this.dangDangNhap = false,
  });

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'ten': ten,
        'email': email,
        'matKhauHash': matKhauHash,
        'ngayTao': ngayTao,
        'dangDangNhap': dangDangNhap ? 1 : 0,
      };

  factory NguoiDungModel.fromMap(Map<String, Object?> m) => NguoiDungModel(
        id: m['id'] as int?,
        ten: m['ten'] as String,
        email: m['email'] as String,
        matKhauHash: m['matKhauHash'] as String,
        ngayTao: m['ngayTao'] as String,
        dangDangNhap: ((m['dangDangNhap'] as int?) ?? 0) == 1,
      );
}
