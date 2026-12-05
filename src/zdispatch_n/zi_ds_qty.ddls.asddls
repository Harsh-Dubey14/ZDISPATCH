//@AccessControl.authorizationCheck: #NOT_REQUIRED
//@EndUserText.label: 'Dispatch Sales Order Quantity'
//@Metadata.ignorePropagatedAnnotations: true
//define view entity ZI_DS_QTY
//  as select from I_SalesOrderItem as Item
//
//  association [0..1] to I_Product               as _Product  on  _Product.Product = Item.Material
//
//  association [0..1] to I_ProductUnitsOfMeasure as _SalesUom on  _SalesUom.Product         = Item.Material
//                                                             and _SalesUom.AlternativeUnit = Item.RequestedQuantityUnit
//{
//  key Item.SalesOrder,
//  key Item.SalesOrderItem,
//
//      Item.Material,
//
//      cast( get_numeric_value( Item.RequestedQuantity ) as abap.dec(23,3) )        as OrderQuantity,
//
//      Item.RequestedQuantityUnit                                                   as SalesUnit,
//      _Product.BaseUnit                                                            as BaseUnit,
//
//      // 1 SalesUnit = ( Numerator / Denominator ) BaseUnit
//      cast( get_numeric_value( _SalesUom.QuantityNumerator )   as abap.dec(13,3) ) as SalesUnitToBaseNmrtr,
//      cast( get_numeric_value( _SalesUom.QuantityDenominator ) as abap.dec(13,3) ) as SalesUnitToBaseDnmntr,
//
//      // order quantity in base unit — operands kept small so p1 + p2 stays < 37
//      cast(   cast( get_numeric_value( Item.RequestedQuantity ) as abap.dec(13,3) )
//            * cast( division(
//                      cast( get_numeric_value( _SalesUom.QuantityNumerator )   as abap.dec(13,3) ),
//                      cast( get_numeric_value( _SalesUom.QuantityDenominator ) as abap.dec(13,3) ),
//                      6 )
//                    as abap.dec(16,6) )
//            as abap.dec(23,3) )                                                    as OrderQuantityInBaseUnit,
//
//      Item.Plant
//}



//commented on 02.12.2026 c-dex
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Dispatch Sales Order Quantity'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZI_DS_QTY
  as select from I_SalesDocumentItem as Item
    inner join   I_SalesOrderItem    as SalesItem on  SalesItem.SalesOrder     = Item.SalesDocument
                                                  and SalesItem.SalesOrderItem = Item.SalesDocumentItem
{
  key Item.SalesDocument                                                     as SalesOrder,
  key Item.SalesDocumentItem                                                 as SalesOrderItem,

      Item.Product                                                           as Material,
      cast( get_numeric_value( Item.OrderQuantity ) as abap.dec(23,3) )      as OrderQuantity,
      Item.OrderQuantityUnit                                                 as SalesUnit,
      Item.BaseUnit,
      Item.Plant,
      SalesItem.SalesDocumentRjcnReason,

      cast( case when Item.OrderQuantityUnit = Item.BaseUnit then 1
                 else Item.OrderToBaseQuantityNmrtr end as abap.dec(13,3) )  as SalesUnitToBaseNmrtr,
      cast( case when Item.OrderQuantityUnit = Item.BaseUnit then 1
                 else Item.OrderToBaseQuantityDnmntr end as abap.dec(13,3) ) as SalesUnitToBaseDnmntr,

      cast( case when Item.OrderQuantityUnit = Item.BaseUnit then get_numeric_value( Item.OrderQuantity )
                 when Item.OrderToBaseQuantityDnmntr > 0 and Item.OrderToBaseQuantityNmrtr > 0
                 then get_numeric_value( Item.OrderQuantity ) * Item.OrderToBaseQuantityNmrtr / Item.OrderToBaseQuantityDnmntr
                 else abap.decfloat34'0' end as abap.dec(23,3) )             as OrderQuantityInBaseUnit
}
