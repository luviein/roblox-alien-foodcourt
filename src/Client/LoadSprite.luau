--!strict
return function(sprite: { size: number, rgba: string }, columns: number): EditableImage?
	local encoding = game:GetService("EncodingService")
	local size = Vector2.new(sprite.size * columns, sprite.size)
	local image = game:GetService("AssetService"):CreateEditableImage({ Size = size })
	if not image then return nil end
	local compressed = encoding:Base64Decode(buffer.fromstring(sprite.rgba))
	local pixels = encoding:DecompressBuffer(compressed, Enum.CompressionAlgorithm.Zstd)
	image:WritePixelsBuffer(Vector2.zero, size, pixels)
	return image
end
