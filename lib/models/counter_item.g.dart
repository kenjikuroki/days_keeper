// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'counter_item.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class CounterItemAdapter extends TypeAdapter<CounterItem> {
  @override
  final int typeId = 0;

  @override
  CounterItem read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return CounterItem(
      title: fields[0] as String,
      startDate: fields[1] as DateTime,
      isCountUp: fields[2] as bool,
      imagePath: fields[3] as String?,
      enableReminder: fields[5] as bool,
      reminderDaysBefore: (fields[6] as List).cast<int>(),
      isAnnual: fields[7] as bool,
    )..order = fields[4] as int?;
  }

  @override
  void write(BinaryWriter writer, CounterItem obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)
      ..write(obj.title)
      ..writeByte(1)
      ..write(obj.startDate)
      ..writeByte(2)
      ..write(obj.isCountUp)
      ..writeByte(3)
      ..write(obj.imagePath)
      ..writeByte(4)
      ..write(obj.order)
      ..writeByte(5)
      ..write(obj.enableReminder)
      ..writeByte(6)
      ..write(obj.reminderDaysBefore)
      ..writeByte(7)
      ..write(obj.isAnnual);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CounterItemAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
