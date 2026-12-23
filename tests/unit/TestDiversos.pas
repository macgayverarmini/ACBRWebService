unit TestDiversos;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpcunit, testutils, testregistry, fphttpclient, fpjson, jsonparser,
  Base64, TestBase;

type
  { TTestDiversos }
  TTestDiversos = class(TTestBase)
  published
    procedure TestPostCargaBalancaCrlfLineEndings;
    procedure TestGetServiceHealth;
    procedure TestGetModeloExtenso;
    procedure TestGetModelosDiversosEBoleto;
    procedure TestPostTraduzValor;
    procedure TestGetModeloValidador;
    procedure TestPostValidar;
    procedure TestPostCargaBalancaToledoMGV6;
    procedure TestPostEscPosSpoolBuffer;
    procedure TestPostGNREToXML;
    procedure TestPostSintegra126Colunas;
    procedure TestPostBoletoRemessaCNAB240;
    procedure TestPostSpedPisCofinsOmitBlocoPSemDados;
    procedure TestPostSpedFiscalSinglePassRttiNullOptionalRecords;
    procedure TestPostCargaBalancaFilizolaSetorIndex;
    procedure TestPostCargaBalancaFilizolaSequenciaSetor;
  end;

implementation

{ TTestDiversos }

procedure TTestDiversos.TestGetServiceHealth;
var
  Client: TFPHTTPClient;
  Resp: TStringStream;
begin
  ExecuteGetTest('/status');
  ExecuteGetTest('/health');

  Client := TFPHTTPClient.Create(nil);
  Resp := TStringStream.Create('');
  try
    Client.HTTPMethod('HEAD', FBaseUrl + '/status', Resp, [200]);
    AssertEquals('HEAD /status deve retornar 200', 200, Client.ResponseStatusCode);
    Client.HTTPMethod('HEAD', FBaseUrl + '/health', Resp, [200]);
    AssertEquals('HEAD /health deve retornar 200', 200, Client.ResponseStatusCode);
  finally
    Resp.Free;
    Client.Free;
  end;
end;

procedure TTestDiversos.TestGetModeloExtenso;
begin
  ExecuteGetTest('/modelo/diversos/extenso');
end;

procedure TTestDiversos.TestGetModelosDiversosEBoleto;
begin
  ExecuteGetTest('/modelo/diversos/cmc7');
  ExecuteGetTest('/modelo/diversos/balanca/instore');
  ExecuteGetTest('/modelo/diversos/balanca/carga');
  ExecuteGetTest('/modelo/diversos/ibpt/config');
  ExecuteGetTest('/modelo/diversos/ead');
  ExecuteGetTest('/modelo/diversos/calc-digito');
  ExecuteGetTest('/modelo/diversos/mail');
  ExecuteGetTest('/modelo/boleto/pix-qrcode');
  ExecuteGetTest('/modelo/certificados/upload');
end;

procedure TTestDiversos.TestPostTraduzValor;
var
  Client: TFPHTTPClient;
  Response: String;
  Json, RespJson: TJSONObject;
begin
  Client := TFPHTTPClient.Create(nil);
  try
    Client.AddHeader('Content-Type', 'application/json');
    Json := TJSONObject.Create;
    try
      Json.Add('Valor', 123.45);
      Client.RequestBody := TStringStream.Create(Json.AsJSON);
      try
        Response := Client.Post(FBaseUrl + '/diversos/extenso');
      finally
        Client.RequestBody.Free;
      end;
      CheckResponse(Response, 200, Client.ResponseStatusCode);
      RespJson := GetJSON(Response) as TJSONObject;
      try
        AssertTrue('Texto por extenso nao deve ser vazio', RespJson.Get('Texto', '') <> '');
      finally
        RespJson.Free;
      end;
    finally
      Json.Free;
    end;
  finally
    Client.Free;
  end;
end;

procedure TTestDiversos.TestGetModeloValidador;
begin
  ExecuteGetTest('/modelo/diversos/validador');
end;

procedure TTestDiversos.TestPostValidar;
var
  Client: TFPHTTPClient;
  Response: String;
  Json: TJSONObject;
begin
  Client := TFPHTTPClient.Create(nil);
  try
    Client.AddHeader('Content-Type', 'application/json');
    Json := TJSONObject.Create;
    try
      Json.Add('TipoDocto', 'docCPF');
      Json.Add('Documento', '12345678909');
      Client.RequestBody := TStringStream.Create(Json.AsJSON);
      try
        Response := Client.Post(FBaseUrl + '/diversos/validador');
      finally
        Client.RequestBody.Free;
      end;
      AssertEquals('Status code mismatch', 200, Client.ResponseStatusCode);
      AssertTrue('Expected boolean JSON response',
        (LowerCase(Trim(Response)) = 'true') or (LowerCase(Trim(Response)) = 'false'));
    finally
      Json.Free;
    end;
  finally
    Client.Free;
  end;
end;

procedure TTestDiversos.TestPostCargaBalancaToledoMGV6;
var
  Client: TFPHTTPClient;
  Response: String;
  Payload, ProdItem, RespJson: TJSONObject;
  ArrProd: TJSONArray;
begin
  Client := TFPHTTPClient.Create(nil);
  try
    Client.AddHeader('Content-Type', 'application/json');
    Payload := TJSONObject.Create;
    try
      Payload.Add('Modelo', 'modToledoMGV6');
      ArrProd := TJSONArray.Create;
      ProdItem := TJSONObject.Create;
      ProdItem.Add('Codigo', 101);
      ProdItem.Add('Descricao', 'PRODUTO EXEMPLO KG');
      ProdItem.Add('ValorVenda', 19.90);
      ProdItem.Add('Validade', 5);
      ProdItem.Add('Tipo', 'tpvPeso');
      ProdItem.Add('TipoValidade', 'tpvDias');
      ArrProd.Add(ProdItem);
      Payload.Add('Produtos', ArrProd);

      Client.RequestBody := TStringStream.Create(Payload.AsJSON);
      try
        Response := Client.Post(FBaseUrl + '/diversos/balanca/carga');
      finally
        Client.RequestBody.Free;
      end;

      CheckResponse(Response, 200, Client.ResponseStatusCode);
      RespJson := GetJSON(Response) as TJSONObject;
      try
        AssertEquals('Carga balanca deve retornar status sucesso', 'sucesso', RespJson.Get('status', ''));
        AssertNotNull('Deve retornar lista de arquivos gerados', RespJson.Find('arquivos'));
      finally
        RespJson.Free;
      end;
    finally
      Payload.Free;
    end;
  finally
    Client.Free;
  end;
end;

procedure TTestDiversos.TestPostEscPosSpoolBuffer;
var
  Client: TFPHTTPClient;
  Response: String;
  Payload, RespJson: TJSONObject;
  BufferArr: TJSONArray;
begin
  Client := TFPHTTPClient.Create(nil);
  try
    Client.AddHeader('Content-Type', 'application/json');
    Payload := TJSONObject.Create;
    try
      Payload.Add('Modelo', 'ppEscPosEpson');
      Payload.Add('PaginaDeCodigo', 'pc850');
      Payload.Add('Porta', '');
      BufferArr := TJSONArray.Create;
      BufferArr.Add('</zera><ce>EMPRESA EXEMPLO LTDA</ce>');
      BufferArr.Add('</corte_parcial>');
      Payload.Add('Buffer', BufferArr);

      Client.RequestBody := TStringStream.Create(Payload.AsJSON);
      try
        Response := Client.Post(FBaseUrl + '/escpos/escpos');
      finally
        Client.RequestBody.Free;
      end;

      CheckResponse(Response, 200, Client.ResponseStatusCode);
      RespJson := GetJSON(Response) as TJSONObject;
      try
        AssertEquals('EscPos spool deve retornar status sucesso', 'sucesso', RespJson.Get('status', ''));
        AssertEquals('Modelo RTTI deve ser ppEscPosEpson', 'ppEscPosEpson', RespJson.Get('modelo', ''));
        AssertTrue('spool_base64 nao deve ser vazio', RespJson.Get('spool_base64', '') <> '');
      finally
        RespJson.Free;
      end;
    finally
      Payload.Free;
    end;
  finally
    Client.Free;
  end;
end;

procedure TTestDiversos.TestPostGNREToXML;
var
  Client: TFPHTTPClient;
  Response, DecodedXml: String;
  Payload, CfgObj, GeralObj, RespJson: TJSONObject;
begin
  Client := TFPHTTPClient.Create(nil);
  try
    Client.AddHeader('Content-Type', 'application/json');
    Payload := TJSONObject.Create;
    try
      CfgObj := CreateConfigJSON;
      GeralObj := CfgObj.Find('Geral') as TJSONObject;
      if Assigned(GeralObj) then
        GeralObj.Strings['VersaoDF'] := 've200';
      Payload.Add('config', CfgObj);

      Payload.Add('c01_UfFavorecida', 'SP');
      Payload.Add('c02_receita', 100099);
      Payload.Add('c27_tipoIdentificacaoEmitente', 1);
      Payload.Add('c03_idContribuinteEmitente', '12345678000195');
      Payload.Add('c28_tipoDocOrigem', 10);
      Payload.Add('c04_docOrigem', '1001');
      Payload.Add('c06_valorPrincipal', 100.00);
      Payload.Add('c10_valorTotal', 100.00);
      Payload.Add('c14_dataVencimento', '2026-12-31');
      Payload.Add('c33_dataPagamento', '2026-12-31');
      Payload.Add('c16_razaoSocialEmitente', 'EMPRESA EXEMPLO LTDA');
      Payload.Add('c18_enderecoEmitente', 'AVENIDA EXEMPLO, 1000');
      Payload.Add('c19_municipioEmitente', '50308');
      Payload.Add('c20_ufEnderecoEmitente', 'SP');
      Payload.Add('c21_cepEmitente', '01001000');

      Client.RequestBody := TStringStream.Create(Payload.AsJSON);
      try
        Response := Client.Post(FBaseUrl + '/gnre/gnre-to-xml');
      finally
        Client.RequestBody.Free;
      end;

      CheckResponse(Response, 200, Client.ResponseStatusCode);
      RespJson := GetJSON(Response) as TJSONObject;
      try
        AssertEquals('GNREToXML deve retornar status sucesso', 'sucesso', RespJson.Get('status', ''));
        DecodedXml := DecodeStringBase64(RespJson.Get('xml', ''));
        AssertTrue('XML GNRE deve conter TDadosGNRE', Pos('TDadosGNRE', DecodedXml) > 0);
      finally
        RespJson.Free;
      end;
    finally
      Payload.Free;
    end;
  finally
    Client.Free;
  end;
end;

procedure TTestDiversos.TestPostSintegra126Colunas;
var
  Client: TFPHTTPClient;
  Response, RawTxt: String;
  Payload, Reg10, Reg11, RespJson: TJSONObject;
  SL: TStringList;
  I: Integer;
begin
  Client := TFPHTTPClient.Create(nil);
  try
    Client.AddHeader('Content-Type', 'application/json');
    Payload := TJSONObject.Create;
    try
      Payload.Add('VersaoValidador', 'vv524');
      Reg10 := TJSONObject.Create;
      Reg10.Add('CNPJ', '12345678000195');
      Reg10.Add('Inscricao', '110042490114');
      Reg10.Add('RazaoSocial', 'EMPRESA EXEMPLO COMERCIO E INDUSTRIA LTDA');
      Reg10.Add('Cidade', 'SAO PAULO');
      Reg10.Add('Estado', 'SP');
      Reg10.Add('Telefone', '1130000000');
      Reg10.Add('DataInicial', '2026-01-01');
      Reg10.Add('DataFinal', '2026-01-31');
      Reg10.Add('CodigoConvenio', '3');
      Reg10.Add('NaturezaInformacoes', '3');
      Reg10.Add('FinalidadeArquivo', '1');
      Payload.Add('Registro10', Reg10);

      Reg11 := TJSONObject.Create;
      Reg11.Add('Endereco', 'AVENIDA EXEMPLO CONCEICAO');
      Reg11.Add('Numero', '1000');
      Reg11.Add('Bairro', 'CENTRO');
      Reg11.Add('Cep', '01001000');
      Reg11.Add('Responsavel', 'RESPONSAVEL TECNICO');
      Reg11.Add('Telefone', '1130000000');
      Payload.Add('Registro11', Reg11);

      Client.RequestBody := TStringStream.Create(Payload.AsJSON);
      try
        Response := Client.Post(FBaseUrl + '/sintegra/gerar');
      finally
        Client.RequestBody.Free;
      end;

      CheckResponse(Response, 200, Client.ResponseStatusCode);
      RespJson := GetJSON(Response) as TJSONObject;
      try
        AssertEquals('Sintegra status deve ser sucesso', 'sucesso', RespJson.Get('status', ''));
        RawTxt := DecodeStringBase64(RespJson.Get('arquivo_base64', ''));
        AssertTrue('Sintegra TXT nao deve ser vazio', RawTxt <> '');
        SL := TStringList.Create;
        try
          SL.Text := RawTxt;
          AssertTrue('Sintegra deve ter ao menos 3 linhas (10, 11, 90)', SL.Count >= 3);
          for I := 0 to SL.Count - 1 do
            if SL[I] <> '' then
              AssertEquals('Linha ' + IntToStr(I) + ' deve ter exatamente 126 colunas', 126, Length(SL[I]));
        finally
          SL.Free;
        end;
      finally
        RespJson.Free;
      end;
    finally
      Payload.Free;
    end;
  finally
    Client.Free;
  end;
end;

procedure TTestDiversos.TestPostBoletoRemessaCNAB240;
var
  Client: TFPHTTPClient;
  Response: String;
  Payload, CfgObj, BancoObj, CedenteObj, TitObj, SacadoObj, RespJson: TJSONObject;
  ArrTit: TJSONArray;
begin
  Client := TFPHTTPClient.Create(nil);
  try
    Client.AddHeader('Content-Type', 'application/json');
    Payload := TJSONObject.Create;
    try
      CfgObj := TJSONObject.Create;
      CfgObj.Add('LayoutRemessa', 'c240');
      CfgObj.Add('RemoveAcentosArqRemessa', True);

      BancoObj := TJSONObject.Create;
      BancoObj.Add('Numero', 1);
      BancoObj.Add('TipoCobranca', 'cobBancoDoBrasil');
      CfgObj.Add('Banco', BancoObj);

      CedenteObj := TJSONObject.Create;
      CedenteObj.Add('Nome', 'EMPRESA EXEMPLO LTDA');
      CedenteObj.Add('CNPJCPF', '12345678000195');
      CedenteObj.Add('TipoInscricao', 'pJuridica');
      CedenteObj.Add('Agencia', '1234');
      CedenteObj.Add('AgenciaDigito', '5');
      CedenteObj.Add('Conta', '00012345');
      CedenteObj.Add('ContaDigito', '6');
      CedenteObj.Add('Convenio', '1234567');
      CedenteObj.Add('CodigoCedente', '1234567');
      CedenteObj.Add('Modalidade', '19');
      CedenteObj.Add('Logradouro', 'AVENIDA EXEMPLO');
      CedenteObj.Add('NumeroRes', '1000');
      CedenteObj.Add('Bairro', 'CENTRO');
      CedenteObj.Add('Cidade', 'SAO PAULO');
      CedenteObj.Add('UF', 'SP');
      CedenteObj.Add('CEP', '01001000');
      CfgObj.Add('Cedente', CedenteObj);
      Payload.Add('config', CfgObj);

      Payload.Add('LayoutRemessa', 'c240');
      Payload.Add('NumeroRemessa', 1);

      ArrTit := TJSONArray.Create;
      TitObj := TJSONObject.Create;
      TitObj.Add('Carteira', '17');
      TitObj.Add('NossoNumero', '0000000001');
      TitObj.Add('NumeroDocumento', 'NF-1001');
      TitObj.Add('Vencimento', '2026-12-31');
      TitObj.Add('DataDocumento', '2026-11-20');
      TitObj.Add('ValorDocumento', 250.00);
      TitObj.Add('EspecieDoc', 'DM');
      TitObj.Add('Aceite', 'atNao');

      SacadoObj := TJSONObject.Create;
      SacadoObj.Add('NomeSacado', 'CLIENTE EXEMPLO LTDA');
      SacadoObj.Add('CNPJCPF', '00000000000191');
      SacadoObj.Add('Logradouro', 'RUA EXEMPLO');
      SacadoObj.Add('Numero', '100');
      SacadoObj.Add('Bairro', 'CENTRO');
      SacadoObj.Add('Cidade', 'SAO PAULO');
      SacadoObj.Add('UF', 'SP');
      SacadoObj.Add('CEP', '01002000');
      TitObj.Add('Sacado', SacadoObj);
      ArrTit.Add(TitObj);
      Payload.Add('Titulos', ArrTit);

      Client.RequestBody := TStringStream.Create(Payload.AsJSON);
      try
        Response := Client.Post(FBaseUrl + '/boleto/remessa');
      finally
        Client.RequestBody.Free;
      end;

      CheckResponse(Response, 200, Client.ResponseStatusCode);
      RespJson := GetJSON(Response) as TJSONObject;
      try
        AssertEquals('Remessa CNAB 240 deve retornar status sucesso', 'sucesso', RespJson.Get('status', ''));
        AssertTrue('remessa_base64 nao deve ser vazio', RespJson.Get('remessa_base64', '') <> '');
      finally
        RespJson.Free;
      end;
    finally
      Payload.Free;
    end;
  finally
    Client.Free;
  end;
end;

procedure TTestDiversos.TestPostSpedPisCofinsOmitBlocoPSemDados;
var
  Client: TFPHTTPClient;
  Response, RawTxt: String;
  Payload, RespJson: TJSONObject;

  function MakeBlocoSemDados(const ARegKey: String): TJSONObject;
  var
    RegObj: TJSONObject;
  begin
    Result := TJSONObject.Create;
    RegObj := TJSONObject.Create;
    RegObj.Add('IND_MOV', 'imSemDados');
    Result.Add(ARegKey, RegObj);
  end;

var
  Bloco0, Reg0000, Reg0001, Reg0900, BlocoM, RegM001: TJSONObject;
begin
  Client := TFPHTTPClient.Create(nil);
  try
    Client.AddHeader('Content-Type', 'application/json');
    Payload := TJSONObject.Create;
    try
      Payload.Add('DT_INI', '2026-01-01');
      Payload.Add('DT_FIN', '2026-01-31');

      Bloco0 := TJSONObject.Create;
      Reg0000 := TJSONObject.Create;
      Reg0000.Add('COD_VER', 'vlVersao320');
      Reg0000.Add('TIPO_ESCRIT', 'tpEscrOriginal');
      Reg0000.Add('IND_SIT_ESP', 'indNenhum');
      Reg0000.Add('DT_INI', '2026-01-01');
      Reg0000.Add('DT_FIN', '2026-01-31');
      Reg0000.Add('NOME', 'EMPRESA EXEMPLO LTDA');
      Reg0000.Add('CNPJ', '12345678000195');
      Reg0000.Add('UF', 'ES');
      Reg0000.Add('COD_MUN', 3203205);
      Reg0000.Add('IND_NAT_PJ', 'indNatPJSocEmpresariaGeral');
      Reg0000.Add('IND_ATIV', 'indAtivOutros');
      Bloco0.Add('Registro0000', Reg0000);

      Reg0001 := TJSONObject.Create;
      Reg0001.Add('IND_MOV', 'imComDados');
      Reg0001.Add('Registro0110', TJSONNull.Create);
      Reg0900 := TJSONObject.Create;
      Reg0900.Add('REC_TOTAL_BLOCO_A', 0.00);
      Reg0900.Add('REC_NRB_BLOCO_A', TJSONNull.Create);
      Reg0900.Add('REC_TOTAL_BLOCO_C', 1500.50);
      Reg0900.Add('REC_NRB_BLOCO_C', TJSONNull.Create);
      Reg0900.Add('REC_TOTAL_BLOCO_D', 0.00);
      Reg0900.Add('REC_NRB_BLOCO_D', TJSONNull.Create);
      Reg0900.Add('REC_TOTAL_BLOCO_F', 0.00);
      Reg0900.Add('REC_NRB_BLOCO_F', TJSONNull.Create);
      Reg0900.Add('REC_TOTAL_BLOCO_I', 0.00);
      Reg0900.Add('REC_NRB_BLOCO_I', TJSONNull.Create);
      Reg0900.Add('REC_TOTAL_BLOCO_1', 0.00);
      Reg0900.Add('REC_NRB_BLOCO_1', TJSONNull.Create);
      Reg0900.Add('REC_TOTAL_PERIODO', 1500.50);
      Reg0900.Add('REC_TOTAL_NRB_PERIODO', TJSONNull.Create);
      Reg0001.Add('Registro0900', Reg0900);
      Bloco0.Add('Registro0001', Reg0001);
      Payload.Add('Bloco_0', Bloco0);

      Payload.Add('Bloco_A', MakeBlocoSemDados('RegistroA001'));
      Payload.Add('Bloco_C', MakeBlocoSemDados('RegistroC001'));
      Payload.Add('Bloco_D', MakeBlocoSemDados('RegistroD001'));
      Payload.Add('Bloco_F', MakeBlocoSemDados('RegistroF001'));
      Payload.Add('Bloco_I', MakeBlocoSemDados('RegistroI001'));

      BlocoM := TJSONObject.Create;
      RegM001 := TJSONObject.Create;
      RegM001.Add('IND_MOV', 'imComDados');
      RegM001.Add('RegistroM200', TJSONNull.Create);
      RegM001.Add('RegistroM600', TJSONNull.Create);
      BlocoM.Add('RegistroM001', RegM001);
      Payload.Add('Bloco_M', BlocoM);

      Payload.Add('Bloco_1', MakeBlocoSemDados('Registro1001'));

      Client.RequestBody := TStringStream.Create(Payload.AsJSON);
      try
        Response := Client.Post(FBaseUrl + '/sped/piscofins/gerar');
      finally
        Client.RequestBody.Free;
      end;

      CheckResponse(Response, 200, Client.ResponseStatusCode);
      RespJson := GetJSON(Response) as TJSONObject;
      try
        AssertEquals('SPED PisCofins status deve ser sucesso', 'sucesso', RespJson.Get('status', ''));
        RawTxt := DecodeStringBase64(RespJson.Get('arquivo_base64', ''));
        AssertTrue('Deve auto-instanciar e emitir |0900| via RTTI', Pos('|0900|0,00||1500,50||', RawTxt) > 0);
        AssertEquals('Nao deve conter |0110| quando Registro0110=null', 0, Pos('|0110|', RawTxt));
        AssertTrue('Deve conter |A001|1|', Pos('|A001|1|', RawTxt) > 0);
        AssertTrue('Deve conter |A990|2|', Pos('|A990|2|', RawTxt) > 0);
        AssertTrue('Deve conter |C001|1|', Pos('|C001|1|', RawTxt) > 0);
        AssertTrue('Deve conter |C990|2|', Pos('|C990|2|', RawTxt) > 0);
        AssertTrue('Deve conter |D001|1|', Pos('|D001|1|', RawTxt) > 0);
        AssertTrue('Deve conter |D990|2|', Pos('|D990|2|', RawTxt) > 0);
        AssertTrue('Deve conter |F001|1|', Pos('|F001|1|', RawTxt) > 0);
        AssertTrue('Deve conter |F990|2|', Pos('|F990|2|', RawTxt) > 0);
        AssertTrue('Deve conter |M001|0|', Pos('|M001|0|', RawTxt) > 0);
        AssertEquals('Nao deve conter |M200| quando RegistroM200=null', 0, Pos('|M200|', RawTxt));
        AssertEquals('Nao deve conter |M600| quando RegistroM600=null', 0, Pos('|M600|', RawTxt));
        AssertTrue('Deve conter |1001|1|', Pos('|1001|1|', RawTxt) > 0);
        AssertTrue('Deve conter |1990|2|', Pos('|1990|2|', RawTxt) > 0);
        AssertEquals('Nao deve conter |P001| quando Bloco_P omitido sem Registro0145', 0, Pos('|P001|', RawTxt));
        AssertEquals('Nao deve conter |P990| quando Bloco_P omitido sem Registro0145', 0, Pos('|P990|', RawTxt));
      finally
        RespJson.Free;
      end;
    finally
      Payload.Free;
    end;
  finally
    Client.Free;
  end;
end;

procedure TTestDiversos.TestPostSpedFiscalSinglePassRttiNullOptionalRecords;
var
  Client: TFPHTTPClient;
  Response, RawTxt: String;
  Payload, Bloco0, Reg0000, Reg0001, Reg0100, Reg0190Item, BlocoE, RegE001, RegE100, RespJson: TJSONObject;
  Arr0190, ArrE100: TJSONArray;
begin
  Client := TFPHTTPClient.Create(nil);
  try
    Client.AddHeader('Content-Type', 'application/json');
    Payload := TJSONObject.Create;
    try
      Payload.Add('DT_INI', '2026-01-01');
      Payload.Add('DT_FIN', '2026-01-31');

      Bloco0 := TJSONObject.Create;
      Reg0000 := TJSONObject.Create;
      Reg0000.Add('COD_VER', 'vlVersao119');
      Reg0000.Add('COD_FIN', 'raOriginal');
      Reg0000.Add('DT_INI', '2026-01-01');
      Reg0000.Add('DT_FIN', '2026-01-31');
      Reg0000.Add('NOME', 'EMPRESA EXEMPLO LTDA');
      Reg0000.Add('CNPJ', '12345678000195');
      Reg0000.Add('UF', 'ES');
      Reg0000.Add('IE', '080000000');
      Reg0000.Add('COD_MUN', 3203205);
      Reg0000.Add('IND_PERFIL', 'pfPerfilA');
      Reg0000.Add('IND_ATIV', 'atOutros');
      Bloco0.Add('Registro0000', Reg0000);

      Reg0001 := TJSONObject.Create;
      Reg0001.Add('IND_MOV', 'imComDados');
      Reg0001.Add('Registro0005', TJSONNull.Create);
      Reg0100 := TJSONObject.Create;
      Reg0100.Add('NOME', 'CONTADOR EXEMPLO');
      Reg0100.Add('CPF', '12345678909');
      Reg0100.Add('CRC', 'ES000001');
      Reg0100.Add('COD_MUN', 3203205);
      Reg0001.Add('Registro0100', Reg0100);
      Arr0190 := TJSONArray.Create;
      Reg0190Item := TJSONObject.Create;
      Reg0190Item.Add('UNID', 'UN');
      Reg0190Item.Add('DESCR', 'UNIDADE');
      Arr0190.Add(Reg0190Item);
      Reg0001.Add('Registro0190', Arr0190);
      Bloco0.Add('Registro0001', Reg0001);
      Payload.Add('Bloco_0', Bloco0);

      BlocoE := TJSONObject.Create;
      RegE001 := TJSONObject.Create;
      RegE001.Add('IND_MOV', 'imComDados');
      ArrE100 := TJSONArray.Create;
      RegE100 := TJSONObject.Create;
      RegE100.Add('DT_INI', '2026-01-01');
      RegE100.Add('DT_FIN', '2026-01-31');
      ArrE100.Add(RegE100);
      RegE001.Add('RegistroE100', ArrE100);
      BlocoE.Add('RegistroE001', RegE001);
      Payload.Add('Bloco_E', BlocoE);

      Client.RequestBody := TStringStream.Create(Payload.AsJSON);
      try
        Response := Client.Post(FBaseUrl + '/sped/gerar');
      finally
        Client.RequestBody.Free;
      end;

      CheckResponse(Response, 200, Client.ResponseStatusCode);
      RespJson := GetJSON(Response) as TJSONObject;
      try
        AssertEquals('SPED Fiscal status deve ser sucesso', 'sucesso', RespJson.Get('status', ''));
        RawTxt := DecodeStringBase64(RespJson.Get('arquivo_base64', ''));
        AssertTrue('Deve emitir |0190|UN|UNIDADE|', Pos('|0190|UN|UNIDADE|', RawTxt) > 0);
        AssertEquals('Nao deve emitir |0005| quando Registro0005=null', 0, Pos('|0005|', RawTxt));
        AssertEquals('Nao deve emitir |9900|0005| quando Registro0005=null', 0, Pos('|9900|0005|', RawTxt));
        AssertTrue('Deve emitir |0100| obrigatorio 1:1 no Bloco 0', Pos('|0100|CONTADOR EXEMPLO|', RawTxt) > 0);
        AssertTrue('Deve emitir |E110| obrigatorio 1:1 no E100', Pos('|E110|0,00|', RawTxt) > 0);
        AssertTrue('Deve emitir |9900|E110|1|', Pos('|9900|E110|1|', RawTxt) > 0);
      finally
        RespJson.Free;
      end;
    finally
      Payload.Free;
    end;
  finally
    Client.Free;
  end;
end;

procedure TTestDiversos.TestPostCargaBalancaFilizolaSetorIndex;
var
  Client: TFPHTTPClient;
  Response, SetorTxt: String;
  Payload, ProdItem, SetorObj, TecladoObj, RespJson, FileObj: TJSONObject;
  ArrProd, ArrFiles: TJSONArray;
  I: Integer;
begin
  Client := TFPHTTPClient.Create(nil);
  try
    Client.AddHeader('Content-Type', 'application/json');
    Payload := TJSONObject.Create;
    try
      Payload.Add('Modelo', 'modFilizola');
      ArrProd := TJSONArray.Create;
      ProdItem := TJSONObject.Create;
      ProdItem.Add('Codigo', 101);
      ProdItem.Add('Descricao', 'ALCATRA KG');
      ProdItem.Add('ValorVenda', 49.90);
      ProdItem.Add('Validade', 3);
      ProdItem.Add('Tipo', 'tpvPeso');
      SetorObj := TJSONObject.Create;
      SetorObj.Add('Codigo', 1);
      SetorObj.Add('Descricao', 'ACOUGUE');
      ProdItem.Add('Setor', SetorObj);
      TecladoObj := TJSONObject.Create;
      TecladoObj.Add('Tecla', 1);
      ProdItem.Add('Teclado', TecladoObj);
      ArrProd.Add(ProdItem);
      Payload.Add('Produtos', ArrProd);

      Client.RequestBody := TStringStream.Create(Payload.AsJSON);
      try
        Response := Client.Post(FBaseUrl + '/diversos/balanca/carga');
      finally
        Client.RequestBody.Free;
      end;

      CheckResponse(Response, 200, Client.ResponseStatusCode);
      RespJson := GetJSON(Response) as TJSONObject;
      try
        AssertEquals('Carga Filizola deve retornar status sucesso', 'sucesso', RespJson.Get('status', ''));
        ArrFiles := RespJson.Arrays['arquivos'];
        SetorTxt := '';
        for I := 0 to ArrFiles.Count - 1 do
        begin
          FileObj := ArrFiles.Objects[I];
          if UpperCase(FileObj.Get('nome', '')) = 'SETORTXT.TXT' then
            SetorTxt := DecodeStringBase64(FileObj.Get('conteudo_base64', ''));
        end;
        AssertTrue('SETORTXT.TXT deve ser gerado para modFilizola', SetorTxt <> '');
        AssertTrue('SETORTXT.TXT deve conter setor e produto nativos do TACBrCargaBal', Pos('ACOUGUE     000101', SetorTxt) > 0);
      finally
        RespJson.Free;
      end;
    finally
      Payload.Free;
    end;
  finally
    Client.Free;
  end;
end;

{ SETORTXT.TXT da Filizola: a sequencia (colunas 19-22) e a posicao do produto na carga (i + 1) com 4 digitos,
  "0001", "0003" - nunca "0100"/"0300" (defeito do ACBrCargaBal no FPC 64 bits, ver CorrigirSequenciaSetorFilizola).
  O produto do meio nao tem setor nem tecla, entao nao gera linha, mas ainda conta na sequencia. }
procedure TTestDiversos.TestPostCargaBalancaFilizolaSequenciaSetor;
var
  Client: TFPHTTPClient;
  Response, SetorTxt: String;
  Payload, RespJson, FileObj: TJSONObject;
  ArrProd, ArrFiles: TJSONArray;
  Linhas: TStringList;
  I: Integer;

  function NovoProduto(ACodigo: Integer; const ADescricao, ASetor: String; ATecla: Integer): TJSONObject;
  var
    SetorObj, TecladoObj: TJSONObject;
  begin
    Result := TJSONObject.Create;
    Result.Add('Codigo', ACodigo);
    Result.Add('Descricao', ADescricao);
    Result.Add('ValorVenda', 10.0);
    Result.Add('Validade', 3);
    Result.Add('Tipo', 'tpvPeso');
    SetorObj := TJSONObject.Create;
    SetorObj.Add('Codigo', 1);
    SetorObj.Add('Descricao', ASetor);
    Result.Add('Setor', SetorObj);
    TecladoObj := TJSONObject.Create;
    TecladoObj.Add('Tecla', ATecla);
    Result.Add('Teclado', TecladoObj);
  end;

begin
  Client := TFPHTTPClient.Create(nil);
  Linhas := TStringList.Create;
  try
    Client.AddHeader('Content-Type', 'application/json');
    Payload := TJSONObject.Create;
    try
      Payload.Add('Modelo', 'modFilizola');
      ArrProd := TJSONArray.Create;
      ArrProd.Add(NovoProduto(101, 'CONTRA FILE KG', 'ACOUGUE', 1));
      ArrProd.Add(NovoProduto(102, 'SEM SETOR KG', '', 0));
      ArrProd.Add(NovoProduto(103, 'QUEIJO KG', 'FRIOS', 3));
      Payload.Add('Produtos', ArrProd);

      Client.RequestBody := TStringStream.Create(Payload.AsJSON);
      try
        Response := Client.Post(FBaseUrl + '/diversos/balanca/carga');
      finally
        Client.RequestBody.Free;
      end;

      CheckResponse(Response, 200, Client.ResponseStatusCode);
      RespJson := GetJSON(Response) as TJSONObject;
      try
        AssertEquals('Carga Filizola deve retornar status sucesso', 'sucesso', RespJson.Get('status', ''));
        ArrFiles := RespJson.Arrays['arquivos'];
        SetorTxt := '';
        for I := 0 to ArrFiles.Count - 1 do
        begin
          FileObj := ArrFiles.Objects[I];
          if UpperCase(FileObj.Get('nome', '')) = 'SETORTXT.TXT' then
            SetorTxt := DecodeStringBase64(FileObj.Get('conteudo_base64', ''));
        end;
        Linhas.Text := SetorTxt;
        AssertEquals('SETORTXT.TXT deve ter uma linha por produto com setor ou tecla', 2, Linhas.Count);
        AssertEquals('Linha do produto 1 (sequencia 0001)', 'ACOUGUE     0001010001001', Linhas[0]);
        AssertEquals('Linha do produto 3 (sequencia 0003)', 'FRIOS       0001030003003', Linhas[1]);
      finally
        RespJson.Free;
      end;
    finally
      Payload.Free;
    end;
  finally
    Linhas.Free;
    Client.Free;
  end;
end;

procedure TTestDiversos.TestPostCargaBalancaCrlfLineEndings;
var
  Client: TFPHTTPClient;
  Response, RawContent, FileName: String;
  Payload, ProdObj, SetorObj, RespJson, FileObj: TJSONObject;
  ArrProd, ArrFiles: TJSONArray;
  I, J: Integer;
begin
  Client := TFPHTTPClient.Create(nil);
  try
    Client.AddHeader('Content-Type', 'application/json');
    Payload := TJSONObject.Create;
    try
      Payload.Add('Modelo', 'modToledoMGV6');
      ArrProd := TJSONArray.Create;
      ProdObj := TJSONObject.Create;
      ProdObj.Add('Codigo', 101);
      ProdObj.Add('Descricao', 'PICANHA BOVINA KG');
      ProdObj.Add('ValorVenda', 69.90);
      ProdObj.Add('Validade', 5);
      ProdObj.Add('Tipo', 'tpvPeso');
      SetorObj := TJSONObject.Create;
      SetorObj.Add('Codigo', 1);
      SetorObj.Add('Descricao', 'ACOUGUE');
      ProdObj.Add('Setor', SetorObj);
      ArrProd.Add(ProdObj);
      Payload.Add('Produtos', ArrProd);

      Client.RequestBody := TStringStream.Create(Payload.AsJSON);
      try
        Response := Client.Post(FBaseUrl + '/diversos/balanca/carga');
      finally
        Client.RequestBody.Free;
      end;

      CheckResponse(Response, 200, Client.ResponseStatusCode);
      RespJson := GetJSON(Response) as TJSONObject;
      try
        AssertEquals('Carga Toledo MGV6 deve retornar status sucesso', 'sucesso', RespJson.Get('status', ''));
        ArrFiles := RespJson.Arrays['arquivos'];
        AssertTrue('Carga Toledo MGV6 deve retornar arquivos TXT', ArrFiles.Count > 0);
        for I := 0 to ArrFiles.Count - 1 do
        begin
          FileObj := ArrFiles.Objects[I];
          FileName := FileObj.Get('nome', '');
          RawContent := DecodeStringBase64(FileObj.Get('conteudo_base64', ''));
          if RawContent = '' then
            Continue;
          AssertTrue(FileName + ' deve terminar com CRLF (#13#10)',
            (Length(RawContent) >= 2) and
            (RawContent[Length(RawContent) - 1] = #13) and
            (RawContent[Length(RawContent)] = #10));
          for J := 1 to Length(RawContent) do
          begin
            if RawContent[J] = #10 then
              AssertTrue(FileName + ' contem LF isolado sem CR na posicao ' + IntToStr(J),
                (J > 1) and (RawContent[J - 1] = #13));
          end;
        end;
      finally
        RespJson.Free;
      end;
    finally
      Payload.Free;
    end;
  finally
    Client.Free;
  end;
end;

initialization
  RegisterTest(TTestDiversos);
end.
