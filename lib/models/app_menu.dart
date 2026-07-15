enum AppMenuId {
  dashboard,
  pasien,
  gudang,
  kasir;

  String get label => switch (this) {
        AppMenuId.dashboard => 'Dashboard',
        AppMenuId.pasien => 'Pasien',
        AppMenuId.gudang => 'Gudang',
        AppMenuId.kasir => 'Kasir',
      };

  String get description => switch (this) {
        AppMenuId.dashboard => 'Ringkasan dan statistik klinik',
        AppMenuId.pasien => 'Data pasien, pemilik, dan pengingat',
        AppMenuId.gudang => 'Inventori dan stok barang',
        AppMenuId.kasir => 'Transaksi dan riwayat pembayaran',
      };

  String get firestoreKey => name;

  static AppMenuId? fromString(String value) {
    for (final menu in AppMenuId.values) {
      if (menu.name == value) return menu;
    }
    return null;
  }

  static const configurableMenus = AppMenuId.values;
}
