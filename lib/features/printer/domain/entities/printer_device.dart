class PrinterDevice {
  const PrinterDevice({required this.name, required this.macAddress});

  final String name;
  final String macAddress;

  @override
  bool operator ==(Object other) =>
      other is PrinterDevice &&
      other.name == name &&
      other.macAddress == macAddress;

  @override
  int get hashCode => Object.hash(name, macAddress);
}
