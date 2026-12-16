package plib.heaps;

class AudioManager
{
	public static var music:hxd.snd.Channel;

	public static function changeMusic(to:hxd.res.Sound, fadeTime:Float)
	{
		if (music == null)
		{
			music = to.play(true);
			music.volume = 0;
			if (fadeTime == 0)
			{
				music.volume = 1;
			}
			else
			{
				music.fadeTo(1, fadeTime, null);
			}
			return;
		}

		if (fadeTime == 0)
		{
			music.stop();
			music = to.play(true);
			return;
		}

		var old = music;

		old.fadeTo(0, fadeTime * 0.5, function()
		{
			music = to.play(true);
			music.fadeTo(1, fadeTime * 0.5, null);
		});
	}
}
