@EndUserText.label: 'Read Size Set Item for Change'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_STOCK'
define root custom entity zce_box_stock
{
  key SetItemKey        : abap.char(120);
      SalesOrder        : abap.char(10);
      SalesOrderItem    : abap.numc(6);
      material_code     : matnr;
      batch_box         : abap.char(20);
      batch_set         : abap.char(20);
      plant             : werks_d;
      storage_location  : lgort_d;
      batch_sort_string : abap.char(20);
      quantity          : abap.dec(13,3);
      @Semantics.user.createdBy: true  
      CreatedBy         : abap.char(12);
      @Semantics.systemDateTime.createdAt: true
      CreatedAt         : abap.dec(21,7);
      @Semantics.user.lastChangedBy: true
      ChangedBy         : abap.char(12);
      @Semantics.systemDateTime.lastChangedAt: true
      ChangedAt         : abap.dec(21,7);
      RowStatus         : abap.char(10);
      IsNew             : abap_boolean;
      IsChanged         : abap_boolean;

      Status            : abap.char(20);
      Message           : abap.char(255);
}
