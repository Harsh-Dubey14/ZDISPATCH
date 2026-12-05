@EndUserText.label: 'Read Size Set Item for Change'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_BATCH'
define root custom entity ZCE_DISPATCH_BATCH
{

  key BoxPackId          : sysuuid_x16;
  key ItemId             : sysuuid_x16;
  key Batch              : charg_d;
      Plant              : werks_d;
      StorageLoc         : lgort_d;

      SalesOrder         : vbeln_va;
      SalesOrderItem     : posnr_va;
      Product            : matnr;

      ProductionOrder    : aufnr;
      StyleName          : abap.char(80);
      Color              : abap.char(50);
      ZSize              : abap.char(50);

      from_sto_lock      : lgort_d;
      to_sto_lock        : lgort_d;

      Quantity           : abap.dec(16,3); // existing (BAG unit)
      QuantityBase       : abap.dec(16,3); // NEW (material base unit)
      QuantityUnit       : meins;          // NEW (BAG)
      QuantityBaseUnit   : meins;          // NEW (material base unit)
      delivery           : abap.char(10);

      Recdbatch          : charg_d;
      Barcode            : abap.char(12);

      MessageType        : abap.char(1);
      Message            : abap.char(255);

      CreatedBy          : abp_creation_user;
      CreatedAt          : abp_creation_tstmpl;
      ChangedBy          : abp_locinst_lastchange_user;
      ChangedAt          : abp_locinst_lastchange_tstmpl;
      LocalLastChangedAt : abp_lastchange_tstmpl;

}
