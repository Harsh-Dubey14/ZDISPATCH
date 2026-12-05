@EndUserText.label: 'Dispatch Batch Scan Validation'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DISPATCH_BATCH_SCAN'
define custom entity ZCE_DISPATCH_BATCH_SCAN
{
  key Batch            : abap.char(10);
      SalesOrder       : abap.char(10);
      SalesOrderItem   : abap.char(6);
      Product          : abap.char(40);
      Plant            : abap.char(4);
      delivery         : abap.char(10);
      Color            : abap.char(40);
      ZSize            : abap.char(255);
      StorageLoc       : abap.char(4);

      @Semantics.quantity.unitOfMeasure: 'QuantityUnit'
      Quantity         : abap.quan(16,3);
      @Semantics.unitOfMeasure: true
      QuantityUnit     : abap.unit(3);

      @Semantics.quantity.unitOfMeasure: 'QuantityBaseUnit'
      QuantityBase     : abap.quan(16,3);
      QuantityBaseUnit : abap.unit(3);

      MessageType      : abap.char(1);
      Message          : abap.char(255);
}
