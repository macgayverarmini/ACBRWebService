unit TestOFX;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpcunit, testutils, testregistry, fphttpclient, fpjson, jsonparser,
  Base64, TestBase;

type
  { TTestOFX }
  TTestOFX = class(TTestBase)
  private
    function PostImportar(const AConteudo: RawByteString; out AStatus: Integer): TJSONObject;
  published
    procedure TestGetModeloOFXImportar;
    procedure TestPostImportarExtratoCp1252;
    procedure TestPostImportarConteudoQueNaoEOFX;
    procedure TestPostImportarSemArquivo;
  end;

implementation

const
  // Extrato OFX SGML no formato usado por bancos brasileiros: CHARSET 1252,
  // sem cabecalho UTF-8, com acento (MANUTENCAO com C cedilha e A til em 1252).
  COFXCp1252 =
    'OFXHEADER:100'#13#10 +
    'DATA:OFXSGML'#13#10 +
    'VERSION:102'#13#10 +
    'ENCODING:USASCII'#13#10 +
    'CHARSET:1252'#13#10 +
    #13#10 +
    '<OFX><BANKMSGSRSV1><STMTTRNRS><STMTRS><CURDEF>BRL' +
    '<BANKACCTFROM><BANKID>0077<BRANCHID>0001<ACCTID>123456<ACCTTYPE>CHECKING</BANKACCTFROM>' +
    '<BANKTRANLIST><DTSTART>20261201<DTEND>20261202' +
    '<STMTTRN><TRNTYPE>DEBIT<DTPOSTED>20261201120000[-3:BRT]<TRNAMT>-10.50' +
    '<FITID>202612010001<CHECKNUM>1001<MEMO>TARIFA MANUTEN'#$C7#$C3'O</STMTTRN>' +
    '<STMTTRN><TRNTYPE>CREDIT<DTPOSTED>20261202<TRNAMT>1500.00' +
    '<FITID>202612020002<MEMO>PIX RECEBIDO</STMTTRN>' +
    '</BANKTRANLIST><LEDGERBAL><BALAMT>1489.50<DTASOF>20261202</LEDGERBAL>' +
    '</STMTRS></STMTTRNRS></BANKMSGSRSV1></OFX>';

{ TTestOFX }

function TTestOFX.PostImportar(const AConteudo: RawByteString; out AStatus: Integer): TJSONObject;
var
  Client: TFPHTTPClient;
  Body: TJSONObject;
  Response: String;
  Parsed: TJSONData;
begin
  Result := nil;
  Client := TFPHTTPClient.Create(nil);
  Body := TJSONObject.Create;
  try
    Client.AddHeader('Content-Type', 'application/json');
    if AConteudo <> '' then
      Body.Add('arquivo_base64', EncodeStringBase64(AConteudo));
    Client.RequestBody := TStringStream.Create(Body.AsJSON);
    try
      Response := Client.Post(FBaseUrl + '/ofx/importar');
    finally
      Client.RequestBody.Free;
    end;
    AStatus := Client.ResponseStatusCode;
    Parsed := GetJSON(Response);
    if Parsed is TJSONObject then
      Result := TJSONObject(Parsed)
    else
      Parsed.Free;
  finally
    Body.Free;
    Client.Free;
  end;
end;

procedure TTestOFX.TestGetModeloOFXImportar;
begin
  ExecuteGetTest('/modelo/ofx/importar');
end;

procedure TTestOFX.TestPostImportarExtratoCp1252;
var
  Json: TJSONObject;
  Itens: TJSONArray;
  Item: TJSONObject;
  CodigoHttp: Integer;
begin
  Json := PostImportar(COFXCp1252, CodigoHttp);
  try
    AssertEquals('Status code', 200, CodigoHttp);
    AssertNotNull('Resposta JSON', Json);
    AssertEquals('status', 'sucesso', Json.Get('status', ''));
    AssertEquals('BankID', '0077', Json.Objects['Cabecalho'].Get('BankID', ''));
    AssertEquals('AccountID', '123456', Json.Objects['Cabecalho'].Get('AccountID', ''));

    Itens := Json.Arrays['Itens'];
    AssertEquals('Quantidade de itens', 2, Itens.Count);

    Item := Itens.Objects[0];
    AssertEquals('MovType item 1', 'D', Item.Get('MovType', ''));
    AssertEquals('MovDate item 1', '2026-12-01', Item.Get('MovDate', ''));
    AssertEquals('Value item 1', '-10.50', Item.Get('Value', ''));
    AssertEquals('ID item 1', '202612010001', Item.Get('ID', ''));
    AssertEquals('Document item 1', '1001', Item.Get('Document', ''));
    AssertTrue('Description item 1 convertida para UTF-8',
      UTF8Decode(Item.Get('Description', '')) =
        UnicodeString('TARIFA MANUTEN') + WideChar($00C7) + WideChar($00C3) + UnicodeString('O'));

    Item := Itens.Objects[1];
    AssertEquals('MovType item 2', 'C', Item.Get('MovType', ''));
    AssertEquals('Value item 2', '1500.00', Item.Get('Value', ''));
  finally
    Json.Free;
  end;
end;

procedure TTestOFX.TestPostImportarConteudoQueNaoEOFX;
var
  Json: TJSONObject;
  CodigoHttp: Integer;
begin
  Json := PostImportar('isto nao e um extrato', CodigoHttp);
  try
    AssertEquals('Status code', 400, CodigoHttp);
    AssertEquals('status', 'erro', Json.Get('status', ''));
  finally
    Json.Free;
  end;
end;

procedure TTestOFX.TestPostImportarSemArquivo;
var
  Json: TJSONObject;
  CodigoHttp: Integer;
begin
  Json := PostImportar('', CodigoHttp);
  try
    AssertEquals('Status code', 400, CodigoHttp);
    AssertEquals('status', 'erro', Json.Get('status', ''));
  finally
    Json.Free;
  end;
end;

initialization
  RegisterTest(TTestOFX);

end.
