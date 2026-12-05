@EndUserText.label: 'Read Size Set Item for Change'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_SALES'
define root custom entity ZCE_DISPATCH_SALES
{
      @UI.selectionField:[{ position: 10 }]
  key SalesOrder       : abap.char(10);
      @UI.selectionField:[{ position: 20 }]
  key SalesOrderItem   : abap.char(6);
      @UI.selectionField:[{ position: 30 }]
  key delivery         : abap.char(10);
      @UI.selectionField:[{ position: 40 }]
  key DeliveryItem     : posnr;
      Product          : abap.char(40);
      Color            : abap.char(20);
      ZSize            : abap.char(20);
      Plant            : abap.char(4);

      OrderQty         : abap.dec(13,3);
      OrderQtyBase     : abap.dec(13,3);
      OrderSalesUnit   : meins;
      OrderBaseUnit    : meins;
      PcQty            : abap.dec( 13,3);
      AvailableQty     : abap.dec(13,3);
      AvailableQtybg   : abap.dec(13,3);
      PendingQty       : abap.dec(13,3);
      @Semantics.quantity.unitOfMeasure: 'PendingBaseUnit'
      PendingQtyBase   : abap.dec(13,3);
      PendingSalesUnit : meins;
      PendingBaseUnit  : meins;

      DISQty           : abap.dec(13,3);
      DISQtyBase       : abap.dec(13,3);
      DISSalesUnit     : meins;
      DISBaseUnit      : meins;

      Customer         : abap.char(10);
      CustomerName     : abap.char(80);
      SalesOrg         : abap.char(4);
      action           : abap.char(10);

      zwbqty           : abap.dec(13,3);
      zwbqtybase       : abap.dec(13,3);
      zwbsalesunit     : meins;
      zwbbaseunit      : meins;

      zwobqty          : abap.dec(13,3);
      zwobqtybase      : abap.dec(13,3);
      zwobsalesunit    : meins;
      zwobbaseunit     : meins;
      zunit            : meins;
      zqty             : abap.dec(13,3);
      pstatus          : abap.char(1);
      goods            : abap.char(1);
      @Semantics.user.createdBy: true
      CreatedBy        : abap.char(12);
      @Semantics.systemDateTime.createdAt: true
      CreatedAt        : abap.dec(21,7);
      @Semantics.user.lastChangedBy: true
      ChangedBy        : abap.char(12);
      @Semantics.systemDateTime.lastChangedAt: true
      ChangedAt        : abap.dec(21,7);
      RowStatus        : abap.char(10);
      IsNew            : abap_boolean;
      IsChanged        : abap_boolean;

      Status           : abap.char(20);
      Message          : abap.char(255);

}
