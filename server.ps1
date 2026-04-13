$port = 8000
$root = Split-Path -Parent $MyInvocation.MyCommand.Path

$contentTypes = @{
  ".html" = "text/html; charset=utf-8"
  ".css" = "text/css; charset=utf-8"
  ".js" = "application/javascript; charset=utf-8"
  ".png" = "image/png"
  ".jpg" = "image/jpeg"
  ".jpeg" = "image/jpeg"
  ".pdf" = "application/pdf"
  ".svg" = "image/svg+xml"
  ".json" = "application/json; charset=utf-8"
}

$endpoint = [System.Net.IPEndPoint]::new([System.Net.IPAddress]::Loopback, $port)
$listener = [System.Net.Sockets.TcpListener]::new($endpoint)
$listener.Start()

try {
  while ($true) {
    $client = $listener.AcceptTcpClient()

    try {
      $stream = $client.GetStream()
      $reader = [System.IO.StreamReader]::new($stream)
      $requestLine = $reader.ReadLine()

      if ([string]::IsNullOrWhiteSpace($requestLine)) {
        continue
      }

      while ($reader.Peek() -ge 0) {
        $headerLine = $reader.ReadLine()
        if ([string]::IsNullOrWhiteSpace($headerLine)) {
          break
        }
      }

      $parts = $requestLine.Split(' ')
      $requestPath = if ($parts.Length -ge 2) { $parts[1] } else { "/" }
      $requestPath = $requestPath.Split('?')[0].TrimStart('/')

      if ([string]::IsNullOrWhiteSpace($requestPath)) {
        $requestPath = "index.html"
      }

      $requestPath = $requestPath -replace '/', '\'
      $filePath = Join-Path $root $requestPath

      if ((Test-Path $filePath) -and -not (Get-Item $filePath).PSIsContainer) {
        $extension = [System.IO.Path]::GetExtension($filePath).ToLowerInvariant()
        $contentType = $contentTypes[$extension]
        if (-not $contentType) {
          $contentType = "application/octet-stream"
        }

        $body = [System.IO.File]::ReadAllBytes($filePath)
        $statusLine = "HTTP/1.1 200 OK`r`n"
      } else {
        $body = [System.Text.Encoding]::UTF8.GetBytes("404 Not Found")
        $contentType = "text/plain; charset=utf-8"
        $statusLine = "HTTP/1.1 404 Not Found`r`n"
      }

      $headers = (
        $statusLine +
        "Content-Type: $contentType`r`n" +
        "Content-Length: $($body.Length)`r`n" +
        "Connection: close`r`n`r`n"
      )

      $headerBytes = [System.Text.Encoding]::ASCII.GetBytes($headers)
      $stream.Write($headerBytes, 0, $headerBytes.Length)
      $stream.Write($body, 0, $body.Length)
      $stream.Flush()
    }
    finally {
      if ($reader) { $reader.Dispose() }
      if ($stream) { $stream.Dispose() }
      $client.Close()
    }
  }
}
finally {
  $listener.Stop()
}
