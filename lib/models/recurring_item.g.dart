// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recurring_item.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class RecurringItemAdapter extends TypeAdapter<RecurringItem> {
  @override
  final int typeId = 3;

  @override
  RecurringItem read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return RecurringItem(
      id: fields[0] as String,
      description: fields[1] as String,
      amount: fields[2] as double,
      isIncome: fields[3] as bool,
      frequency: fields[4] as String,
      isPaid: fields[5] as bool,
      triggerDay: fields[6] as int,
      endDate: fields[7] as DateTime?,
      principal: fields[8] as double?,
      interestRate: fields[9] as double?,
      paymentCount: fields[10] as int?,
      startDate: fields[11] as DateTime?,
      totalAmount: fields[12] as double?,
      paymentsMade: fields[13] as int,
      autoRecord: fields[14] as bool,
      walletId: fields[15] as String,
    );
  }

  @override
  void write(BinaryWriter writer, RecurringItem obj) {
    writer
      ..writeByte(16)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.description)
      ..writeByte(2)
      ..write(obj.amount)
      ..writeByte(3)
      ..write(obj.isIncome)
      ..writeByte(4)
      ..write(obj.frequency)
      ..writeByte(5)
      ..write(obj.isPaid)
      ..writeByte(6)
      ..write(obj.triggerDay)
      ..writeByte(7)
      ..write(obj.endDate)
      ..writeByte(8)
      ..write(obj.principal)
      ..writeByte(9)
      ..write(obj.interestRate)
      ..writeByte(10)
      ..write(obj.paymentCount)
      ..writeByte(11)
      ..write(obj.startDate)
      ..writeByte(12)
      ..write(obj.totalAmount)
      ..writeByte(13)
      ..write(obj.paymentsMade)
      ..writeByte(14)
      ..write(obj.autoRecord)
      ..writeByte(15)
      ..write(obj.walletId);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecurringItemAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
