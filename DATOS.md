# Datos del despliegue

Red testnet: Sepolia
EOA del despliegue (owner): 0x2A6BbDb9271603Aa2A1BC0cfa79c247Eb4979C0D

| Contrato       | Address | Verificado (enlace) |
|----------------|---------|---------------------|
| JoyfeToken     | 0x4154F5f7D0DA041eAC8742a707702b382E855B9A | https://sepolia.etherscan.io/address/0x4154F5f7D0DA041eAC8742a707702b382E855B9A#code |
| JoyfeWhitelist | 0x1F3d8bf5B29045F018C65bfeb43a60b5bbC3348c | https://sepolia.etherscan.io/address/0x1F3d8bf5B29045F018C65bfeb43a60b5bbC3348c#code |
| JoyfeGame      | 0xE9eaA7d0e8a2472547fd4B87D6ea61dD611E7Ce5 | https://sepolia.etherscan.io/address/0xE9eaA7d0e8a2472547fd4B87D6ea61dD611E7Ce5#code |

| Requisito | Prueba realizada | TX hash |
|-----------|------------------|---------|
| F-1 | Mint desde cuenta no autorizada (revertido) | 0x24d3bd401c14dc31f9b774ba6c59287579eef39a4b5f1cfdad4c6f018ca1ab09 |
| F-2 | Permitir, banear y consultar estado en Whitelist | 0xecc9f964798a2821ae1261a88e726d761ab262e2bc14753b19d823300af22576 |
| F-3 | Permitir y banear jugador desde JoyfeGame | 0xc3b70da6fcd9fd477642ba51202994a1723f2e13422969050d4243fce4b530b8 |
| F-4 | Registro del jugador y rechazo de cuenta no permitida | 0x45202215f8d178e09edef8d54d12faf271a2c9799c57b30bfef925e189105821 |
| F-5 | Swap ETH a JOY | 0xce18f5811772cfeaf5b8665c125f17552b7beb4d02f9112ab10587e8de34a494 |
| F-6 | Crear ítem y activar/desactivar en catálogo | 0x6a7613d2b91a49ace925ca41ad2e5245f8367c9b4696367aaf540285406be1ab |
| F-7 | Approve en JoyfeToken y compra de ítem en JoyfeGame | 0x4bc7a73bf35e79f86d4f3e6d118392879378b6e3f20866a8d3e85f245acf2870 |
| F-8 | Consulta de perfil e inventario de jugador | (consulta view - captura en Evidencias) |
| F-9 | Swap que supera el umbral y retira ETH al owner automáticamente | 0x4f7a1f3a59bd995a0a050d1a728894bcbf70dc95a78356b0fea546f0f55a5913 |
| F-10 | Recompensar jugador con JOY desde JoyfeGame | 0x736c21a1a60110e0bbb0db0d00f37bb1a4fb852a5b33f3dd3bbd3fef1a303836 |
