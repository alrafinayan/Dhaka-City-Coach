extends SceneTree
# Build from the supplied texture kit. Keep original PNGs outside the APK.
const SOURCE := "res://../art-source/district/"
var atlas:=Image.create_empty(1024,1024,false,Image.FORMAT_RGB8)

func place(file:String, x:int, y:int, w:int, h:int, clip:=Rect2i()):
	var src:=Image.load_from_file(ProjectSettings.globalize_path(SOURCE+file+".png"))
	assert(src and not src.is_empty())
	if clip.has_area(): src=src.get_region(clip)
	src.convert(Image.FORMAT_RGB8)
	src.resize(w,h,Image.INTERPOLATE_LANCZOS)
	atlas.blit_rect(src,Rect2i(0,0,w,h),Vector2i(x,y))

func _initialize():
	for n in 6:
		place("building-facade-%d"%(n+1),n%4*256,n/4*256,256,256)
	place("sidewalk-tiles-curb",512,256,256,256)
	place("grass",768,256,256,256)
	place("shopfront-row",0,512,512,256)
	place("metro-concrete",512,512,256,256)
	place("road-asphalt-lanes",768,512,256,256)
	# Only the lettering band of each illustration goes on the moving mesh.
	for n in 3:
		place("bus-skin-"+["red-yellow","white-green","blue-white"][n],0,768+n*84,896,84,Rect2i(45,339,1780,129))
	place("bus-seat-fabric-red",896,768,128,128)
	assert(atlas.save_png("res://art/district.png")==OK)
	quit()
