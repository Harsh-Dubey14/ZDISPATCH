@EndUserText.label: 'Read Size Set Item for Change'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_OPEN_ORDER'
define root custom entity zce_open_sales_ord
{
  key SetItemKey     : abap.char(120);
      customer       : kunnr; 
      SalesOrder     : abap.char(10);
      SalesOrderItem : abap.numc(6);
      Plant          : abap.char(4);
      Material       : matnr;
      matdesc        : abap.char(40);
      sstring        : abap.char(10);
      ordqty         : abap.dec(23,3);
      avaqty         : abap.dec(23,3);
      pendqty        : abap.dec(23,3);
      @Semantics.user.createdBy: true  
      CreatedBy      : abap.char(12);
      @Semantics.systemDateTime.createdAt: true
      CreatedAt      : abap.dec(21,7);
      @Semantics.user.lastChangedBy: true
      ChangedBy      : abap.char(12);
      @Semantics.systemDateTime.lastChangedAt: true
      ChangedAt      : abap.dec(21,7);
      RowStatus      : abap.char(10);
      IsNew          : abap_boolean;
      IsChanged      : abap_boolean;

      Status         : abap.char(20);
      Message        : abap.char(255);

}
