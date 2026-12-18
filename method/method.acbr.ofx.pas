unit method.acbr.ofx;

{$mode Delphi}
{$M+}

interface

uses
  fpjson, jsonconvert, streamtools, base64, ACBrOFX,
  Classes, SysUtils;

type

  { TACBRModelosJSONOFX }

  TACBRModelosJSONOFX = class
  private
    facbr: TACBrOFX;
  public
    function ModelImportar: TJSONObject;
    constructor Create;
    destructor Destroy; override;
  end;

  { TACBRBridgeOFX }

  // O TACBrOFX expoe o cabecalho e os itens do extrato como CAMPOS publicos
  // (BankID, FinalBalance, TOFXItem.Value...), nao como propriedades RTTI, e
  // guarda os itens numa TList privada. O TJSONTools so enumera propriedades,
  // por isso a leitura desses campos e feita aqui, campo a campo, sem nenhuma
  // regra de negocio: os valores saem exatamente como o ACBr os leu.
  TACBRBridgeOFX = class
  private
    facbr: TACBrOFX;
    function CabecalhoToJson: TJSONObject;
    function ItemToJson(const AItem: TOFXItem): TJSONObject;
    function GravarConteudoTemporario(const AConteudoBase64, ADir: string): string;
  public
    function Importar(const jOFX: TJSONObject): TJSONObject;
    constructor Create;
    destructor Destroy; override;
  end;

implementation

uses
  resource.strings.global;

const
  CCampoArquivoBase64 = 'arquivo_base64';

var
  FormatoValor: TFormatSettings;

// Verifica se os bytes formam UTF-8 valido. Extratos OFX de bancos brasileiros
// costumam vir em CHARSET 1252 sem cabecalho UTF-8; nesse caso o conteudo e
// convertido para UTF-8 antes da leitura, para a resposta JSON ser valida.
function BytesSaoUtf8Validos(const S: RawByteString): Boolean;
var
  I, N, Extra: Integer;
  B: Byte;
begin
  Result := False;
  I := 1;
  N := Length(S);
  while I <= N do
  begin
    B := Ord(S[I]);
    if B < $80 then
      Extra := 0
    else if (B and $E0) = $C0 then
      Extra := 1
    else if (B and $F0) = $E0 then
      Extra := 2
    else if (B and $F8) = $F0 then
      Extra := 3
    else
      Exit;
    if I + Extra > N then
      Exit;
    while Extra > 0 do
    begin
      Inc(I);
      if (Ord(S[I]) and $C0) <> $80 then
        Exit;
      Dec(Extra);
    end;
    Inc(I);
  end;
  Result := True;
end;

function Cp1252ParaUtf8(const S: RawByteString): RawByteString;
var
  Origem: RawByteString;
begin
  Origem := S;
  SetCodePage(Origem, 1252, False);
  Result := UTF8Encode(UnicodeString(Origem));
end;

{ TACBRModelosJSONOFX }

function TACBRModelosJSONOFX.ModelImportar: TJSONObject;
begin
  Result := TJSONTools.SafeObjToJson(facbr, 'Erro ao gerar modelo OFX');
end;

constructor TACBRModelosJSONOFX.Create;
begin
  inherited Create;
  facbr := TACBrOFX.Create(nil);
end;

destructor TACBRModelosJSONOFX.Destroy;
begin
  facbr.Free;
  inherited Destroy;
end;

{ TACBRBridgeOFX }

function TACBRBridgeOFX.CabecalhoToJson: TJSONObject;
begin
  Result := TJSONObject.Create;
  Result.Add('BankID', facbr.BankID);
  Result.Add('BranchID', facbr.BranchID);
  Result.Add('AccountID', facbr.AccountID);
  Result.Add('AccountType', facbr.AccountType);
  Result.Add('BankName', facbr.BankName);
  Result.Add('DateStart', facbr.DateStart);
  Result.Add('DateEnd', facbr.DateEnd);
  Result.Add('FinalBalance', facbr.FinalBalance);
end;

function TACBRBridgeOFX.ItemToJson(const AItem: TOFXItem): TJSONObject;
begin
  Result := TJSONObject.Create;
  Result.Add('OriginalMovType', AItem.OriginalMovType);
  Result.Add('MovType', AItem.MovType);
  Result.Add('MovDate', FormatDateTime('yyyy-mm-dd', AItem.MovDate));
  // Valor como texto com ponto decimal: preserva a precisao do Currency do ACBr
  // e evita ponto flutuante no consumidor.
  Result.Add('Value', FormatCurr('0.00##', AItem.Value, FormatoValor));
  Result.Add('ID', AItem.ID);
  Result.Add('Document', AItem.Document);
  Result.Add('Description', AItem.Description);
  Result.Add('Name', AItem.Name);
  Result.Add('RefNum', AItem.RefNum);
end;

function TACBRBridgeOFX.GravarConteudoTemporario(const AConteudoBase64, ADir: string): string;
var
  Conteudo: RawByteString;
  Arquivo: TFileStream;
begin
  Conteudo := DecodeStringBase64(AConteudoBase64);
  if Conteudo = '' then
    raise Exception.Create('Conteudo OFX vazio ou base64 invalido.');

  if not BytesSaoUtf8Validos(Conteudo) then
    Conteudo := Cp1252ParaUtf8(Conteudo);

  Result := BuildUniqueTempFilePath(ADir, 'ofx_', '.ofx');
  Arquivo := TFileStream.Create(Result, fmCreate);
  try
    Arquivo.WriteBuffer(Pointer(Conteudo)^, Length(Conteudo));
  finally
    Arquivo.Free;
  end;
end;

function TACBRBridgeOFX.Importar(const jOFX: TJSONObject): TJSONObject;
var
  ArquivoTemp: string;
  ConteudoBase64: string;
  Itens: TJSONArray;
  I: Integer;
begin
  ArquivoTemp := '';
  Result := TJSONObject.Create;
  try
    try
      ConteudoBase64 := jOFX.Get(CCampoArquivoBase64, '');
      if Trim(ConteudoBase64) = '' then
        raise Exception.Create('Informe o campo "' + CCampoArquivoBase64 + '" com o conteudo do OFX em base64.');

      ArquivoTemp := GravarConteudoTemporario(ConteudoBase64,
        ExtractFilePath(ParamStr(0)) + 'tmp' + PathDelim);
      facbr.FileOFX := ArquivoTemp;

      if not facbr.Import then
        raise Exception.Create('O conteudo enviado nao e um arquivo OFX.');

      Itens := TJSONArray.Create;
      for I := 0 to facbr.Count - 1 do
        Itens.Add(ItemToJson(facbr.Get(I)));

      Result.Add(RSStatusField, RSStatusSucesso);
      Result.Add('Cabecalho', CabecalhoToJson);
      Result.Add('Itens', Itens);
    except
      on E: Exception do
      begin
        Result.Free;
        raise;
      end;
    end;
  finally
    if (ArquivoTemp <> '') and FileExists(ArquivoTemp) then
      SysUtils.DeleteFile(ArquivoTemp);
  end;
end;

constructor TACBRBridgeOFX.Create;
begin
  inherited Create;
  facbr := TACBrOFX.Create(nil);
end;

destructor TACBRBridgeOFX.Destroy;
begin
  facbr.Free;
  inherited Destroy;
end;

initialization
  FormatoValor := DefaultFormatSettings;
  FormatoValor.DecimalSeparator := '.';
  FormatoValor.ThousandSeparator := #0;

end.
