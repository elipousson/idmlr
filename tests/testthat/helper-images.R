# ICML with an image frame as pandoc writes it, scaled to half its size
pandoc_image <- function(attrs = "", style = "Figure", env = parent.frame()) {
  point <- function(x, y) sprintf('<PathPointType Anchor="%1$s %2$s" LeftDirection="%1$s %2$s" RightDirection="%1$s %2$s"/>', x, y)
  withr::local_tempfile(fileext = ".icml", .local_envir = env, lines = c(
    '<Document DOMVersion="8.0" Self="doc">',
    '<RootParagraphStyleGroup Self="p">', sprintf('<ParagraphStyle Self="ParagraphStyle/%1$s" Name="%1$s"/>', style),
    '</RootParagraphStyleGroup><Story Self="s">',
    sprintf('<ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/%s"><CharacterStyleRange>', style),
    sprintf('<Rectangle Self="uec" StrokeWeight="0" ItemTransform="0.5 0 0 0.5 150 -100"%s>', attrs),
    '<Properties><PathGeometry><GeometryPathType PathOpen="false"><PathPointArray>',
    point(-150, -100), point(-150, 100), point(150, 100), point(150, -100),
    "</PathPointArray></GeometryPathType></PathGeometry></Properties>",
    '<Image Self="ue6" ItemTransform="0.5 0 0 0.5 -150 -100"/>',
    "</Rectangle></CharacterStyleRange></ParagraphStyleRange></Story></Document>"
  ))
}

alt_text <- function(frames) {
  xml2::xml_attr(xml2::xml_find_first(frames, "./ObjectExportOption"), "CustomAltText")
}

png_file <- function(env = parent.frame()) {
  # 1 x 1 pixel
  png <- "89504e470d0a1a0a0000000d49484452000000010000000108060000001f15c4890000000d49444154789c6360000002000001e221bc330000000049454e44ae426082"
  file <- withr::local_tempfile(fileext = ".png", .local_envir = env)
  writeBin(as.raw(strtoi(substring(png, seq(1, nchar(png), 2), seq(2, nchar(png), 2)), 16L)), file)
  normalizePath(file, winslash = "/")
}
