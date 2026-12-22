// Batería corregida para HP Stream 14 (placa 84EC). El controlador de la placa deja la carga
// restante clavada en el 100 %; aquí se le pregunta al chip de la propia batería (SMBus 0x16).
// Solo lee. Se llama también BAT0 y vive dentro de EC0 para que los avisos del controlador le lleguen.
DefinitionBlock ("", "SSDT", 2, "LOCAL", "BATREAL", 0x00000001)
{
    External (\_SB.PCI0.LPCB.EC0, DeviceObj)
    External (\_SB.PCI0.LPCB.EC0.ECOK, IntObj)
    External (\_SB.PCI0.LPCB.EC0.MUT0, MutexObj)
    External (\_SB.PCI0.LPCB.EC0.MUT1, MutexObj)
    External (\_SB.PCI0.LPCB.EC0.SMPR, FieldUnitObj)
    External (\_SB.PCI0.LPCB.EC0.SMST, FieldUnitObj)
    External (\_SB.PCI0.LPCB.EC0.SMAD, FieldUnitObj)
    External (\_SB.PCI0.LPCB.EC0.SMCM, FieldUnitObj)
    External (\_SB.PCI0.LPCB.EC0.SMW0, FieldUnitObj)
    External (\_SB.PCI0.LPCB.EC0.MBTS, FieldUnitObj)
    External (\_SB.PCI0.LPCB.EC0.MBST, FieldUnitObj)
    External (\_SB.PCI0.LPCB.EC0.MCUR, FieldUnitObj)
    External (\_SB.PCI0.LPCB.EC0.MBCV, FieldUnitObj)
    External (\_SB.PCI0.LPCB.EC0.BADC, FieldUnitObj)
    External (\_SB.PCI0.LPCB.EC0.BFCC, FieldUnitObj)
    External (\_SB.PCI0.LPCB.EC0.BVLB, FieldUnitObj)
    External (\_SB.PCI0.LPCB.EC0.BVHB, FieldUnitObj)

    Scope (\_SB.PCI0.LPCB.EC0)
    {
        Device (BAT0)
        {
            Name (_HID, EisaId ("PNP0C0A"))
            Name (_UID, 0x02)
            Name (_PCL, Package (0x01) { \_SB })
            Name (TINI, Zero)              // cuándo se cargó
            Name (TCAR, Zero)              // última consulta al chip
            Name (CARG, 0xFFFFFFFF)        // última carga conocida, mAh
            Name (LLEN, Zero)              // carga completa, mAh
            Name (PBST, Package (0x04) { Zero, 0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFFFFF })
            Name (PBIX, Package (0x14)
            {
                Zero, One, 0xFFFFFFFF, 0xFFFFFFFF, One, 0xFFFFFFFF, Zero, Zero, 0xFFFFFFFF, 0x00017318,
                0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFFFFF, 0xFFFFFFFF, One, One, "Primary", " ", "LION", "HP"
            })

            // Los primeros 5 s dice "sin batería", para que dé tiempo a retirar la definición de fábrica
            Method (_STA, 0, Serialized)
            {
                If ((TINI == Zero)) { TINI = Timer }
                If (((Timer - TINI) < 0x02FAF080)) { Return (0x0F) }
                If ((ECOK == One)) { If (MBTS) { Return (0x1F) } }
                Return (0x0F)
            }

            // Lee un dato de 16 bits del chip. Como mucho espera 3 x 100 ms; si falla, 0xFFFFFFFF
            Method (LEER, 1, Serialized)
            {
                If (Acquire (MUT1, 0x07D0)) { Return (0xFFFFFFFF) }
                Local7 = 0xFFFFFFFF
                Local6 = 0x03
                While ((Local6 > Zero))
                {
                    SMST &= 0x40
                    SMCM = Arg0
                    SMAD = 0x16
                    SMPR = 0x09
                    Local5 = 0x32
                    Local1 = Zero
                    While ((Local5 > Zero))
                    {
                        Local1 = (SMST & 0xBF)
                        If ((Local1 != Zero)) { Break }
                        Sleep (0x02)
                        Local5--
                    }
                    If ((Local1 == 0x80)) { Local7 = SMW0 Break }
                    Local6--
                }
                Release (MUT1)
                If ((Local7 == 0xFFFF)) { Local7 = 0xFFFFFFFF }
                Return (Local7)
            }

            Method (_BIX, 0, Serialized)
            {
                If ((ECOK == One))
                {
                    Local0 = LEER (0x10)                       // carga completa según el chip
                    If (((Local0 == Zero) || (Local0 > 0x2710))) { Local0 = BFCC }
                    If (((Local0 > Zero) && (Local0 <= 0x2710)))
                    {
                        LLEN = Local0
                        PBIX [0x03] = Local0
                        PBIX [0x06] = (Local0 / 0x0A)
                        PBIX [0x07] = (Local0 / 0x14)
                    }
                    PBIX [0x02] = BADC
                    PBIX [0x05] = ((BVHB << 0x08) | BVLB)
                    PBIX [0x08] = LEER (0x17)                  // ciclos
                }
                Return (PBIX)
            }

            Method (_BST, 0, Serialized)
            {
                If ((ECOK != One)) { Return (PBST) }
                If (!Acquire (MUT0, 0x07D0))
                {
                    Local0 = MCUR
                    If ((Local0 & 0x8000)) { Local0 = (0x00010000 - Local0) }
                    PBST [Zero] = (MBST & 0x07)
                    PBST [One] = Local0
                    PBST [0x03] = MBCV
                    Release (MUT0)
                }
                // al chip se le pregunta como mucho cada 20 s
                If (((CARG == 0xFFFFFFFF) || ((Timer - TCAR) > 0x0BEBC200)))
                {
                    Local1 = LEER (0x0F)
                    If ((Local1 <= 0x2710))
                    {
                        If (((LLEN > Zero) && (Local1 > LLEN))) { Local1 = LLEN }
                        CARG = Local1
                    }
                    TCAR = Timer
                }
                PBST [0x02] = CARG
                Return (PBST)
            }
        }
    }
}
