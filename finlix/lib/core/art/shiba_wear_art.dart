import 'wear_shape.dart';

/// Gambar semua pakaian dan aksesori shiba, dihasilkan dari mockup "Halaman shiba".
///
/// - `front*`: potongan SVG tampak depan (kepala: kotak wajah 200x200; badan: kotak duduk 200x214).
/// - `side*`: bentuk tampak samping (kotak 270x200) yang dipakai SVG maupun kanvas.
/// - `curl*`: potongan SVG untuk pose meringkuk.
///
/// Id-nya sama dengan `ShibaOutfit.choices`; 'party' dan 'band' juga dipakai hari spesial.
class ShibaWearArt {
  ShibaWearArt._();

  static const Map<String, ({String base, String far, String line})> tops = {
    'sweater': (base: '#F1A3A0', far: '#D98885', line: '#B9605F'),
    'hoodie': (base: '#7FA6D6', far: '#688EBD', line: '#4A6E9E'),
    'raincoat': (base: '#FFD45C', far: '#E3B53F', line: '#C9982A'),
    'batik': (base: '#8A5A3C', far: '#6F452C', line: '#5C3925'),
  };

  static const Map<String,
      ({String? sock, String? sockFar, String paw, String pawFar, String line, String? sole})> feet = {
    'socks': (sock: '#F4F7FA', sockFar: '#D5DEE6', paw: '#F4F7FA', pawFar: '#D5DEE6', line: '#8FA3B5', sole: null),
    'shoes': (sock: null, sockFar: null, paw: '#E4574F', pawFar: '#C24841', line: '#A3352F', sole: '#FFFFFF'),
    'boots': (sock: '#5DAE8B', sockFar: '#4B9374', paw: '#5DAE8B', pawFar: '#4B9374', line: '#357A5C', sole: '#357A5C'),
  };

  /// Topi dan hiasan kepala, tampak depan.
  static const Map<String, String> frontHead = {
    'bow':
        '<g><path d="M142 46C128 30 118 34 119 46C118 58 128 62 142 46Z" fill="#F2708A" stroke="#B8465F" stroke-width="2"/>'
        '<path d="M142 46C156 30 166 34 165 46C166 58 156 62 142 46Z" fill="#F2708A" stroke="#B8465F" stroke-width="2"/>'
        '<circle cx="142" cy="46" r="6.5" fill="#FF9DB0" stroke="#B8465F" stroke-width="2"/></g>',
    'flower':
        '<g stroke="#D9824A" stroke-width="1.6"><circle cx="58" cy="37" r="8" fill="#FFF3DF"/><circle cx="68" cy="45" r="8" fill="#FFF3DF"/>'
        '<circle cx="64" cy="57" r="8" fill="#FFF3DF"/><circle cx="51" cy="57" r="8" fill="#FFF3DF"/><circle cx="47" cy="45" r="8" fill="#FFF3DF"/>'
        '<circle cx="57.5" cy="48.5" r="6.5" fill="#FFD166"/></g>',
    'beanie':
        '<path d="M56 60C54 30 78 14 100 14C122 14 146 30 144 60Z" fill="#6FA8C9" stroke="#3F7899" stroke-width="2" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M72 22C70 34 70 44 71 52M86 16C85 30 85 42 86 52M114 16C115 30 115 42 114 52M128 22C130 34 130 44 129 52" fill="none" stroke="#5A93B5" stroke-width="3" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M52 54C80 44 120 44 148 54L149 66C120 56 80 56 51 66Z" fill="#EAF4F8" stroke="#3F7899" stroke-width="2" stroke-linejoin="round" stroke-linecap="round"/>'
        '<circle cx="100" cy="10" r="9" fill="#EAF4F8" stroke="#3F7899" stroke-width="2"/>',
    'beret':
        '<path d="M58 58C46 34 78 20 108 24C140 26 156 44 142 58C120 50 82 50 58 58Z" fill="#C9545F" stroke="#8F3440" stroke-width="2" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M58 58C82 48 120 48 142 58" fill="none" stroke="#8F3440" stroke-width="5" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M106 24C106 19 109 17 112 16" fill="none" stroke="#8F3440" stroke-width="4" stroke-linejoin="round" stroke-linecap="round"/>',
    'straw':
        '<path d="M70 48C70 22 84 16 100 16C116 16 130 22 130 48Z" fill="#F3D48A" stroke="#B98A34" stroke-width="2" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M40 56C56 44 144 44 160 56C150 64 50 64 40 56Z" fill="#F3D48A" stroke="#B98A34" stroke-width="2" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M70 40C88 36 112 36 130 40L130 49C112 45 88 45 70 49Z" fill="#D9606F"/>',
    'crown':
        '<path d="M68 52L64 24L83 37L100 18L117 37L136 24L132 52C112 58 88 58 68 52Z" fill="#FFD166" stroke="#C98F22" stroke-width="2.4" stroke-linejoin="round" stroke-linecap="round"/>'
        '<circle cx="100" cy="45" r="4.5" fill="#F2708A"/><circle cx="82" cy="46" r="3" fill="#8FC7E8"/><circle cx="118" cy="46" r="3" fill="#8FC7E8"/>',
    'party':
        '<g transform="translate(0 6)"><path d="M100 14L122 52C108 58 92 58 78 52Z" fill="#8FC7E8" stroke="#4C86AA" stroke-width="2" stroke-linejoin="round"/>'
        '<path d="M93 26L112 35M86 38L117 45" fill="none" stroke="#FFF3DF" stroke-width="5" stroke-linecap="round"/>'
        '<circle cx="100" cy="14" r="6" fill="#FFD166" stroke="#D19A2E" stroke-width="2"/></g>',
    'band':
        '<path d="M52 60C72 45 128 45 148 60" fill="none" stroke="#D83A46" stroke-width="9"/>'
        '<path d="M48.5 68C70 53 130 53 151.5 68" fill="none" stroke="#FFFFFF" stroke-width="8"/>'
        '<path d="M150 60C160 58 168 62 172 70L164 71L166 79C158 76 152 72 149 66Z" fill="#D83A46" stroke="#A92430" stroke-width="1.6" stroke-linejoin="round"/>',
  };

  /// Kacamata, tampak depan.
  static const Map<String, String> frontEye = {
    'round':
        '<path d="M89 95C94 90 106 90 111 95M50 92L40 88M150 92L160 88" fill="none" stroke="#5B3A2E" stroke-width="4" stroke-linecap="round"/>'
        '<circle cx="69" cy="95" r="19" fill="#fff" fill-opacity=".22" stroke="#5B3A2E" stroke-width="4"/>'
        '<circle cx="131" cy="95" r="19" fill="#fff" fill-opacity=".22" stroke="#5B3A2E" stroke-width="4"/>',
    'sun':
        '<path d="M88 90C95 86 105 86 112 90M48 88L40 85M152 88L160 85" fill="none" stroke="#2A2226" stroke-width="4" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M47 84H90C92 100 84 112 70 112C55 112 46 100 47 84Z" fill="#2A2226" stroke="#120D0F" stroke-width="2" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M110 84H153C154 100 145 112 130 112C116 112 108 100 110 84Z" fill="#2A2226" stroke="#120D0F" stroke-width="2" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M55 90L66 90L56 101Z M118 90L129 90L119 101Z" fill="#6A5C66"/>',
    'heart':
        '<g transform="translate(69 96)">'
        '<path d="M0 18C-26 2 -20 -18 -8 -16C-3 -15 0 -11 0 -8C0 -11 3 -15 8 -16C20 -18 26 2 0 18Z" fill="#FF7F9A" stroke="#C4506B" stroke-width="3" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M-13 -6C-12 -10 -9 -11 -7 -10" fill="none" stroke="#FFD3DC" stroke-width="3" stroke-linejoin="round" stroke-linecap="round"/></g>'
        '<g transform="translate(131 96)">'
        '<path d="M0 18C-26 2 -20 -18 -8 -16C-3 -15 0 -11 0 -8C0 -11 3 -15 8 -16C20 -18 26 2 0 18Z" fill="#FF7F9A" stroke="#C4506B" stroke-width="3" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M-13 -6C-12 -10 -9 -11 -7 -10" fill="none" stroke="#FFD3DC" stroke-width="3" stroke-linejoin="round" stroke-linecap="round"/></g>'
        '<path d="M89 92C95 88 105 88 111 92" fill="none" stroke="#C4506B" stroke-width="4" stroke-linejoin="round" stroke-linecap="round"/>',
  };

  /// Hiasan leher, tampak depan.
  static const Map<String, String> frontNeck = {
    'scarf':
        '<path d="M112 136L128 178L112 182L102 142Z" fill="#D9606F" stroke="#A23F4F" stroke-width="2" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M109 172L126 168M111 178L128 173" fill="none" stroke="#FFF3DF" stroke-width="3" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M58 122C76 142 124 142 142 122L145 136C124 156 76 156 55 136Z" fill="#E8798A" stroke="#A23F4F" stroke-width="2" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M74 135L71 148M92 139L91 152M110 139L112 152M127 134L131 147" fill="none" stroke="#FFF3DF" stroke-width="4" stroke-linejoin="round" stroke-linecap="round"/>',
    'bowtie':
        '<path d="M62 126C78 142 122 142 138 126" fill="none" stroke="#3F4E78" stroke-width="6" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M100 143C86 130 74 134 75 144C74 155 86 158 100 143Z M100 143C114 130 126 134 125 144C126 155 114 158 100 143Z" fill="#5B74B5" stroke="#3F4E78" stroke-width="2" stroke-linejoin="round" stroke-linecap="round"/>'
        '<circle cx="100" cy="143" r="5.5" fill="#8299D3" stroke="#3F4E78" stroke-width="2"/>',
    'bandana':
        '<path d="M58 122C76 140 124 140 142 122C138 140 122 160 100 172C78 160 62 140 58 122Z" fill="#5DAE8B" stroke="#357A5C" stroke-width="2" stroke-linejoin="round" stroke-linecap="round"/>'
        '<circle cx="78" cy="142" r="3" fill="#EAF6F0"/><circle cx="100" cy="148" r="3" fill="#EAF6F0"/><circle cx="122" cy="142" r="3" fill="#EAF6F0"/>'
        '<circle cx="90" cy="157" r="3" fill="#EAF6F0"/><circle cx="110" cy="157" r="3" fill="#EAF6F0"/>',
  };

  /// Motif kain baju, tampak depan (dipotong menurut bentuk badan).
  static const Map<String, String> frontTop = {
    'sweater':
        '<path d="M40 132C70 143 130 143 160 132" fill="none" stroke="#FFF3DF" stroke-width="6" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M40 150C70 161 130 161 160 150" fill="none" stroke="#FFF3DF" stroke-width="6" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M40 168C70 179 130 179 160 168" fill="none" stroke="#FFF3DF" stroke-width="6" stroke-linejoin="round" stroke-linecap="round"/>',
    'hoodie':
        '<path d="M88 134V152M112 134V152" fill="none" stroke="#FFF3DF" stroke-width="3" stroke-linejoin="round" stroke-linecap="round"/>',
    'raincoat':
        '<path d="M100 118V186" fill="none" stroke="#C9982A" stroke-width="2.4" stroke-linejoin="round" stroke-linecap="round"/>'
        '<circle cx="107" cy="146" r="3.4" fill="#fff" stroke="#C9982A" stroke-width="1.6"/>'
        '<circle cx="107" cy="160" r="3.4" fill="#fff" stroke="#C9982A" stroke-width="1.6"/>'
        '<circle cx="107" cy="174" r="3.4" fill="#fff" stroke="#C9982A" stroke-width="1.6"/>',
    'batik':
        '<g transform="translate(62 140)"><path d="M0 -7C6 -5 6 5 0 7C-6 5 -6 -5 0 -7Z" fill="#F0C987"/><circle r="1.8" fill="#5C3925"/></g>'
        '<g transform="translate(80 152)"><path d="M0 -7C6 -5 6 5 0 7C-6 5 -6 -5 0 -7Z" fill="#F0C987"/><circle r="1.8" fill="#5C3925"/></g>'
        '<g transform="translate(100 142)"><path d="M0 -7C6 -5 6 5 0 7C-6 5 -6 -5 0 -7Z" fill="#F0C987"/><circle r="1.8" fill="#5C3925"/></g>'
        '<g transform="translate(120 152)"><path d="M0 -7C6 -5 6 5 0 7C-6 5 -6 -5 0 -7Z" fill="#F0C987"/><circle r="1.8" fill="#5C3925"/></g>'
        '<g transform="translate(138 140)"><path d="M0 -7C6 -5 6 5 0 7C-6 5 -6 -5 0 -7Z" fill="#F0C987"/><circle r="1.8" fill="#5C3925"/></g>'
        '<g transform="translate(66 166)"><path d="M0 -7C6 -5 6 5 0 7C-6 5 -6 -5 0 -7Z" fill="#F0C987"/><circle r="1.8" fill="#5C3925"/></g>'
        '<g transform="translate(92 168)"><path d="M0 -7C6 -5 6 5 0 7C-6 5 -6 -5 0 -7Z" fill="#F0C987"/><circle r="1.8" fill="#5C3925"/></g>'
        '<g transform="translate(110 168)"><path d="M0 -7C6 -5 6 5 0 7C-6 5 -6 -5 0 -7Z" fill="#F0C987"/><circle r="1.8" fill="#5C3925"/></g>'
        '<g transform="translate(134 166)"><path d="M0 -7C6 -5 6 5 0 7C-6 5 -6 -5 0 -7Z" fill="#F0C987"/><circle r="1.8" fill="#5C3925"/></g>',
  };

  /// Kaus kaki dan sepatu, tampak depan.
  static const Map<String, String> frontFeet = {
    'socks':
        '<path d="M71 186C71 190 69 194 69 200C69 212 95 212 95 200C95 194 93 190 93 186Z" fill="#F4F7FA" stroke="#8FA3B5" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M71 190H93" fill="none" stroke="#E8798A" stroke-width="3" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M107 186C107 190 105 194 105 200C105 212 131 212 131 200C131 194 129 190 129 186Z" fill="#F4F7FA" stroke="#8FA3B5" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M107 190H129" fill="none" stroke="#E8798A" stroke-width="3" stroke-linejoin="round" stroke-linecap="round"/>',
    'shoes':
        '<path d="M71 188C71 192 67 196 67 201C67 210 97 210 97 201C97 196 93 192 93 188Z" fill="#E4574F" stroke="#A3352F" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M67 205C68 212 96 212 97 205Z" fill="#fff" stroke="#A3352F" stroke-width="1.6" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M78 194L86 198M86 194L78 198" fill="none" stroke="#fff" stroke-width="2" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M107 188C107 192 103 196 103 201C103 210 133 210 133 201C133 196 129 192 129 188Z" fill="#E4574F" stroke="#A3352F" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M103 205C104 212 132 212 133 205Z" fill="#fff" stroke="#A3352F" stroke-width="1.6" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M114 194L122 198M122 194L114 198" fill="none" stroke="#fff" stroke-width="2" stroke-linejoin="round" stroke-linecap="round"/>',
    'boots':
        '<path d="M70 178C70 188 68 196 68 202C68 211 96 211 96 202C96 196 94 188 94 178Z" fill="#5DAE8B" stroke="#357A5C" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M68 206H96" fill="none" stroke="#357A5C" stroke-width="4" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M70 181H94" fill="none" stroke="#8FD0B4" stroke-width="4" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M106 178C106 188 104 196 104 202C104 211 132 211 132 202C132 196 130 188 130 178Z" fill="#5DAE8B" stroke="#357A5C" stroke-width="1.8" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M104 206H132" fill="none" stroke="#357A5C" stroke-width="4" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M106 181H130" fill="none" stroke="#8FD0B4" stroke-width="4" stroke-linejoin="round" stroke-linecap="round"/>',
  };

  /// Topi dan hiasan kepala, tampak samping.
  static const Map<String, List<WearShape>> sideHead = {
    'bow': [
      WearShape('M203 31C197 19.3 190.4 20.2 189.2 27.6C186.8 34.6 192.2 38.5 203 31Z', fill: '#F2708A', line: '#B8465F', width: 1.61),
      WearShape('M203 31C213.8 23.5 219.2 27.4 216.8 34.4C215.6 41.8 209 42.7 203 31Z', fill: '#F2708A', line: '#B8465F', width: 1.61),
      WearShape('M206.9 32C206.4 34.1 204.2 35.4 202 34.9C199.9 34.4 198.6 32.2 199.1 30C199.6 27.9 201.8 26.6 204 27.1C206.1 27.6 207.4 29.8 206.9 32Z', fill: '#FF9DB0', line: '#B8465F', width: 1.61),
    ],
    'flower': [
      WearShape('M187 34.2C187 36.9 184.7 39.1 182 39.1C179.3 39.1 177 36.9 177 34.2C177 31.4 179.3 29.2 182 29.2C184.7 29.2 187 31.4 187 34.2Z', fill: '#FFF3DF', line: '#D9824A', width: 1.24),
      WearShape('M193.5 38.9C193.5 41.6 191.2 43.9 188.5 43.9C185.8 43.9 183.6 41.6 183.6 38.9C183.6 36.2 185.8 33.9 188.5 33.9C191.2 33.9 193.5 36.2 193.5 38.9Z', fill: '#FFF3DF', line: '#D9824A', width: 1.24),
      WearShape('M191 46.6C191 49.3 188.8 51.5 186 51.5C183.3 51.5 181.1 49.3 181.1 46.6C181.1 43.8 183.3 41.6 186 41.6C188.8 41.6 191 43.8 191 46.6Z', fill: '#FFF3DF', line: '#D9824A', width: 1.24),
      WearShape('M182.9 46.6C182.9 49.3 180.7 51.5 178 51.5C175.2 51.5 173 49.3 173 46.6C173 43.8 175.2 41.6 178 41.6C180.7 41.6 182.9 43.8 182.9 46.6Z', fill: '#FFF3DF', line: '#D9824A', width: 1.24),
      WearShape('M180.4 38.9C180.4 41.6 178.2 43.9 175.5 43.9C172.8 43.9 170.5 41.6 170.5 38.9C170.5 36.2 172.8 33.9 175.5 33.9C178.2 33.9 180.4 36.2 180.4 38.9Z', fill: '#FFF3DF', line: '#D9824A', width: 1.24),
      WearShape('M186 41C186 43.2 184.2 45 182 45C179.8 45 178 43.2 178 41C178 38.8 179.8 37 182 37C184.2 37 186 38.8 186 41Z', fill: '#FFD166', line: '#D9824A', width: 1.24),
    ],
    'beanie': [
      WearShape('M172.3 33.7C174.5 9.8 191.7 4.7 203.5 6.7C217.3 9.2 225 22.7 219.6 42.1Z', fill: '#6FA8C9', line: '#3F7899', width: 1.8),
      WearShape('M171 29.5C187.8 26.3 207.5 29.8 222.3 38.5L220.7 47.3C206 38.7 186.3 35.2 169.5 38.3Z', fill: '#EAF4F8', line: '#3F7899', width: 1.8),
      WearShape('M210.2 5.9C209.6 9.4 206.2 11.8 202.7 11.2C199.2 10.6 196.8 7.2 197.4 3.6C198.1 0.1 201.4 -2.3 205 -1.6C208.5 -1 210.9 2.4 210.2 5.9Z', fill: '#EAF4F8', line: '#3F7899', width: 1.8),
    ],
    'beret': [
      WearShape('M186.5 32.8C181.2 17 200.8 12.6 215.6 19.4C229.5 26 229.7 37.3 219.3 42C209.6 35.4 197.9 32.5 186.5 32.8Z', fill: '#C9545F', line: '#8F3440', width: 1.8),
      WearShape('M212 17.5C212.7 14.6 214.9 14.1 216.8 14.6', line: '#8F3440', width: 2.6),
    ],
    'straw': [
      WearShape('M182.8 32.1C186.3 12.4 195.2 9.3 205.9 11.8C216.6 14.3 222.3 20.7 216.9 40Z', fill: '#F3D48A', line: '#B98A34', width: 1.8),
      WearShape('M168.1 28.7C177.7 22.7 224.5 33.5 231.5 43.3C223.1 48.6 174.4 37.3 168.1 28.7Z', fill: '#F3D48A', line: '#B98A34', width: 1.8),
      WearShape('M184.5 22.2C195.1 27.8 208.7 30.9 219.6 30.3L218.2 36.2C207.3 36.7 193.7 33.6 183.2 28.1Z', fill: '#D9606F'),
    ],
    'crown': [
      WearShape('M188.1 31.5L191 12.7L198.6 23L210.4 13.7L216 27.6L227.8 22.5L220.9 40.3C211.4 40.9 196 36.8 188.1 31.5Z', fill: '#FFD166', line: '#C98F22', width: 1.8),
      WearShape('M208.3 31.8C207.9 33.2 206.5 34 205.1 33.6C203.7 33.2 202.9 31.8 203.3 30.4C203.6 29 205.1 28.2 206.4 28.6C207.8 29 208.7 30.4 208.3 31.8Z', fill: '#F2708A'),
    ],
    'party': [
      WearShape('M213.3 5.2L217.2 38.5C208.7 39.2 199.1 36.5 192.2 31.4Z', fill: '#8FC7E8', line: '#4C86AA', width: 1.8),
      WearShape('M205.2 15.3L214.8 23.3M198.6 23.8L215.7 32.9', fill: '#000000', line: '#FFF3DF', width: 3.0),
      WearShape('M217.1 6.3C216.5 8.4 214.3 9.6 212.2 9C210 8.4 208.8 6.2 209.4 4.1C210 1.9 212.2 0.7 214.4 1.3C216.5 1.9 217.7 4.1 217.1 6.3Z', fill: '#FFD166', line: '#D19A2E', width: 1.6),
    ],
    'band': [
      WearShape('M165 51C180 40 205 34 221 44', line: '#FFFFFF', width: 8.0, butt: true),
      WearShape('M165 49C180 38 205 32 220 41', line: '#D83A46', width: 4.5, butt: true),
      WearShape('M165 50C158 50 152 54 149 61L156 61L155 68C161 65 166 60 168 53Z', fill: '#D83A46', line: '#A92430', width: 1.4),
    ],
  };

  /// Kacamata, tampak samping.
  static const Map<String, List<WearShape>> sideEye = {
    'round': [
      WearShape('M203 55L178 51', fill: '#000000', line: '#5B3A2E', width: 2.8),
      WearShape('M231.5 56C231.5 60.4 229.5 64 227 64C224.5 64 222.5 60.4 222.5 56C222.5 51.6 224.5 48 227 48C229.5 48 231.5 51.6 231.5 56Z', fill: '#FFFFFF', line: '#5B3A2E', width: 2.6, alpha: 0.25),
      WearShape('M222 57C222 62.2 217.7 66.5 212.5 66.5C207.3 66.5 203 62.2 203 57C203 51.8 207.3 47.5 212.5 47.5C217.7 47.5 222 51.8 222 57Z', fill: '#FFFFFF', line: '#5B3A2E', width: 2.8, alpha: 0.22),
    ],
    'sun': [
      WearShape('M203 53L178 50', line: '#2A2226', width: 3.0),
      WearShape('M224.5 49.5L232.5 49.5C233.5 58 231 64 228 64C225.5 64 224 58 224.5 49.5Z', fill: '#2A2226', line: '#120D0F', width: 1.4),
      WearShape('M202 49L223.5 49C224.5 59 220 67 212.5 67C205 67 201 59 202 49Z', fill: '#2A2226', line: '#120D0F', width: 1.6),
      WearShape('M206 52.5L213 52.5L207 59.5Z', fill: '#6A5C66'),
    ],
    'heart': [
      WearShape('M203 55L178 51', line: '#C4506B', width: 2.8),
      WearShape('M228.5 65.3C222.5 57.9 223.9 48.7 226.7 49.6C227.8 50.1 228.5 51.9 228.5 53.3C228.5 51.9 229.2 50.1 230.3 49.6C233.1 48.7 234.5 57.9 228.5 65.3Z', fill: '#FF7F9A', line: '#C4506B', width: 1.43),
      WearShape('M225.5 54.2C225.7 52.4 226.4 51.9 226.9 52.4', line: '#FFD3DC', width: 1.3),
      WearShape('M212.5 67.9C197.4 58.7 200.9 47.1 207.9 48.2C210.8 48.8 212.5 51.1 212.5 52.9C212.5 51.1 214.2 48.8 217.1 48.2C224.1 47.1 227.6 58.7 212.5 67.9Z', fill: '#FF7F9A', line: '#C4506B', width: 2.55),
      WearShape('M205 54C205.5 51.7 207.3 51.1 208.4 51.7', line: '#FFD3DC', width: 2.32),
    ],
  };

  /// Bagian yang melingkar di leher, tampak samping.
  static const Map<String, List<WearShape>> sideNeck = {
    'scarf': [
      WearShape('M157 84C166 97 180 103 195 101', line: '#A23F4F', width: 15.0),
      WearShape('M157 84C166 97 180 103 195 101', line: '#E8798A', width: 12.0),
    ],
    'bowtie': [
      WearShape('M157 84C166 97 180 103 195 101', line: '#3F4E78', width: 5.5),
    ],
    'bandana': [
      WearShape('M157 84C166 97 180 103 195 101', line: '#357A5C', width: 11.0),
      WearShape('M157 84C166 97 180 103 195 101', line: '#5DAE8B', width: 8.0),
    ],
  };

  /// Bagian yang menggantung dari leher, tampak samping.
  static const Map<String, List<WearShape>> sideHang = {
    'scarf': [
      WearShape('M183 104L190 130L178 134L170 106Z', fill: '#D9606F', line: '#A23F4F', width: 1.6),
      WearShape('M176 125L188 121', line: '#FFF3DF', width: 3.0),
    ],
    'bowtie': [
      WearShape('M189 105C179.3 98.2 172.3 101.7 173.7 107.8C174.1 114.6 181.7 115.4 189 105Z', fill: '#5B74B5', line: '#3F4E78', width: 1.86),
      WearShape('M189 105C196.5 95.8 204.2 97.2 204.4 103.5C206 110.1 198.9 113 189 105Z', fill: '#5B74B5', line: '#3F4E78', width: 1.86),
      WearShape('M192.4 104.5C192.6 106.4 191.3 108.1 189.5 108.4C187.6 108.6 185.9 107.3 185.6 105.5C185.4 103.6 186.7 101.9 188.5 101.6C190.4 101.4 192.1 102.7 192.4 104.5Z', fill: '#8299D3', line: '#3F4E78', width: 1.86),
    ],
    'bandana': [
      WearShape('M163 93C173 102 186 105 198 101C199 114 194 126 187 134C177 124 167 110 163 93Z', fill: '#5DAE8B', line: '#357A5C', width: 1.8),
      WearShape('M176.2 105C176.2 106.2 175.2 107.2 174 107.2C172.8 107.2 171.8 106.2 171.8 105C171.8 103.8 172.8 102.8 174 102.8C175.2 102.8 176.2 103.8 176.2 105Z', fill: '#EAF6F0'),
      WearShape('M191.2 108C191.2 109.2 190.2 110.2 189 110.2C187.8 110.2 186.8 109.2 186.8 108C186.8 106.8 187.8 105.8 189 105.8C190.2 105.8 191.2 106.8 191.2 108Z', fill: '#EAF6F0'),
      WearShape('M184.2 115C184.2 116.2 183.2 117.2 182 117.2C180.8 117.2 179.8 116.2 179.8 115C179.8 113.8 180.8 112.8 182 112.8C183.2 112.8 184.2 113.8 184.2 115Z', fill: '#EAF6F0'),
      WearShape('M192.2 120C192.2 121.2 191.2 122.2 190 122.2C188.8 122.2 187.8 121.2 187.8 120C187.8 118.8 188.8 117.8 190 117.8C191.2 117.8 192.2 118.8 192.2 120Z', fill: '#EAF6F0'),
    ],
  };

  /// Motif kain baju, tampak samping.
  static const Map<String, List<WearShape>> sideTop = {
    'sweater': [
      WearShape('M124 40C117 80 117 120 124 160', line: '#FFF3DF', width: 6.0),
      WearShape('M142 40C135 80 135 120 142 160', line: '#FFF3DF', width: 6.0),
      WearShape('M160 40C153 80 153 120 160 160', line: '#FFF3DF', width: 6.0),
      WearShape('M178 40C171 80 171 120 178 160', line: '#FFF3DF', width: 6.0),
    ],
    'hoodie': [
      WearShape('M115 40C107 80 107 120 115 160', line: '#688EBD', width: 3.0),
    ],
    'raincoat': [
      WearShape('M115 40C107 80 107 120 115 160', line: '#FFF3DF', width: 3.0),
    ],
    'batik': [
      WearShape('M122 91C128 93 128 103 122 105C116 103 116 93 122 91Z', fill: '#F0C987'),
      WearShape('M123.8 98C123.8 99 123 99.8 122 99.8C121 99.8 120.2 99 120.2 98C120.2 97 121 96.2 122 96.2C123 96.2 123.8 97 123.8 98Z', fill: '#5C3925'),
      WearShape('M124 119C130 121 130 131 124 133C118 131 118 121 124 119Z', fill: '#F0C987'),
      WearShape('M125.8 126C125.8 127 125 127.8 124 127.8C123 127.8 122.2 127 122.2 126C122.2 125 123 124.2 124 124.2C125 124.2 125.8 125 125.8 126Z', fill: '#5C3925'),
      WearShape('M140 104C146 106 146 116 140 118C134 116 134 106 140 104Z', fill: '#F0C987'),
      WearShape('M141.8 111C141.8 112 141 112.8 140 112.8C139 112.8 138.2 112 138.2 111C138.2 110 139 109.2 140 109.2C141 109.2 141.8 110 141.8 111Z', fill: '#5C3925'),
      WearShape('M146 83C152 85 152 95 146 97C140 95 140 85 146 83Z', fill: '#F0C987'),
      WearShape('M147.8 90C147.8 91 147 91.8 146 91.8C145 91.8 144.2 91 144.2 90C144.2 89 145 88.2 146 88.2C147 88.2 147.8 89 147.8 90Z', fill: '#5C3925'),
      WearShape('M162 71C168 73 168 83 162 85C156 83 156 73 162 71Z', fill: '#F0C987'),
      WearShape('M163.8 78C163.8 79 163 79.8 162 79.8C161 79.8 160.2 79 160.2 78C160.2 77 161 76.2 162 76.2C163 76.2 163.8 77 163.8 78Z', fill: '#5C3925'),
      WearShape('M164 95C170 97 170 107 164 109C158 107 158 97 164 95Z', fill: '#F0C987'),
      WearShape('M165.8 102C165.8 103 165 103.8 164 103.8C163 103.8 162.2 103 162.2 102C162.2 101 163 100.2 164 100.2C165 100.2 165.8 101 165.8 102Z', fill: '#5C3925'),
      WearShape('M158 121C164 123 164 133 158 135C152 133 152 123 158 121Z', fill: '#F0C987'),
      WearShape('M159.8 128C159.8 129 159 129.8 158 129.8C157 129.8 156.2 129 156.2 128C156.2 127 157 126.2 158 126.2C159 126.2 159.8 127 159.8 128Z', fill: '#5C3925'),
      WearShape('M178 83C184 85 184 95 178 97C172 95 172 85 178 83Z', fill: '#F0C987'),
      WearShape('M179.8 90C179.8 91 179 91.8 178 91.8C177 91.8 176.2 91 176.2 90C176.2 89 177 88.2 178 88.2C179 88.2 179.8 89 179.8 90Z', fill: '#5C3925'),
      WearShape('M180 109C186 111 186 121 180 123C174 121 174 111 180 109Z', fill: '#F0C987'),
      WearShape('M181.8 116C181.8 117 181 117.8 180 117.8C179 117.8 178.2 117 178.2 116C178.2 115 179 114.2 180 114.2C181 114.2 181.8 115 181.8 116Z', fill: '#5C3925'),
      WearShape('M196 97C202 99 202 109 196 111C190 109 190 99 196 97Z', fill: '#F0C987'),
      WearShape('M197.8 104C197.8 105 197 105.8 196 105.8C195 105.8 194.2 105 194.2 104C194.2 103 195 102.2 196 102.2C197 102.2 197.8 103 197.8 104Z', fill: '#5C3925'),
      WearShape('M202 121C208 123 208 133 202 135C196 133 196 123 202 121Z', fill: '#F0C987'),
      WearShape('M203.8 128C203.8 129 203 129.8 202 129.8C201 129.8 200.2 129 200.2 128C200.2 127 201 126.2 202 126.2C203 126.2 203.8 127 203.8 128Z', fill: '#5C3925'),
    ],
  };

  /// Motif kain baju saat meringkuk.
  static const Map<String, String> curlTop = {
    'sweater':
        '<path d="M108 30C120 80 120 130 112 170" fill="none" stroke="#FFF3DF" stroke-width="7" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M132 30C144 80 144 130 136 170" fill="none" stroke="#FFF3DF" stroke-width="7" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M156 30C168 80 168 130 160 170" fill="none" stroke="#FFF3DF" stroke-width="7" stroke-linejoin="round" stroke-linecap="round"/>',
    'hoodie':
        '<path d="M178 30C196 80 202 130 192 170M91 30C107 80 107 130 99 170" fill="none" stroke="#688EBD" stroke-width="3" stroke-linejoin="round" stroke-linecap="round"/>',
    'raincoat':
        '<path d="M165 30C183 80 189 130 179 170M91 30C107 80 107 130 99 170" fill="none" stroke="#FFF3DF" stroke-width="3" stroke-linejoin="round" stroke-linecap="round"/>',
    'batik':
        '<g transform="translate(112 64) scale(1.1)"><path d="M0 -7C6 -5 6 5 0 7C-6 5 -6 -5 0 -7Z" fill="#F0C987"/><circle r="1.8" fill="#5C3925"/></g>'
        '<g transform="translate(118 92) scale(1.1)"><path d="M0 -7C6 -5 6 5 0 7C-6 5 -6 -5 0 -7Z" fill="#F0C987"/><circle r="1.8" fill="#5C3925"/></g>'
        '<g transform="translate(110 118) scale(1.1)"><path d="M0 -7C6 -5 6 5 0 7C-6 5 -6 -5 0 -7Z" fill="#F0C987"/><circle r="1.8" fill="#5C3925"/></g>'
        '<g transform="translate(134 78) scale(1.1)"><path d="M0 -7C6 -5 6 5 0 7C-6 5 -6 -5 0 -7Z" fill="#F0C987"/><circle r="1.8" fill="#5C3925"/></g>'
        '<g transform="translate(140 106) scale(1.1)"><path d="M0 -7C6 -5 6 5 0 7C-6 5 -6 -5 0 -7Z" fill="#F0C987"/><circle r="1.8" fill="#5C3925"/></g>'
        '<g transform="translate(136 134) scale(1.1)"><path d="M0 -7C6 -5 6 5 0 7C-6 5 -6 -5 0 -7Z" fill="#F0C987"/><circle r="1.8" fill="#5C3925"/></g>'
        '<g transform="translate(158 62) scale(1.1)"><path d="M0 -7C6 -5 6 5 0 7C-6 5 -6 -5 0 -7Z" fill="#F0C987"/><circle r="1.8" fill="#5C3925"/></g>'
        '<g transform="translate(164 90) scale(1.1)"><path d="M0 -7C6 -5 6 5 0 7C-6 5 -6 -5 0 -7Z" fill="#F0C987"/><circle r="1.8" fill="#5C3925"/></g>'
        '<g transform="translate(160 120) scale(1.1)"><path d="M0 -7C6 -5 6 5 0 7C-6 5 -6 -5 0 -7Z" fill="#F0C987"/><circle r="1.8" fill="#5C3925"/></g>'
        '<g transform="translate(180 76) scale(1.1)"><path d="M0 -7C6 -5 6 5 0 7C-6 5 -6 -5 0 -7Z" fill="#F0C987"/><circle r="1.8" fill="#5C3925"/></g>'
        '<g transform="translate(182 104) scale(1.1)"><path d="M0 -7C6 -5 6 5 0 7C-6 5 -6 -5 0 -7Z" fill="#F0C987"/><circle r="1.8" fill="#5C3925"/></g>',
  };

  /// Hiasan leher saat meringkuk (kotak wajah).
  static const Map<String, String> curlNeck = {
    'scarf':
        '<path d="M44 142C64 180 136 180 156 142" fill="none" stroke="#A23F4F" stroke-width="22" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M44 142C64 180 136 180 156 142" fill="none" stroke="#E8798A" stroke-width="18" stroke-linejoin="round" stroke-linecap="round"/>',
    'bandana':
        '<path d="M52 146C68 178 132 178 148 146" fill="none" stroke="#357A5C" stroke-width="19" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M52 146C68 178 132 178 148 146" fill="none" stroke="#5DAE8B" stroke-width="15" stroke-linejoin="round" stroke-linecap="round"/>',
    'bowtie':
        '<g transform="translate(100 163) scale(1.0)">'
        '<path d="M0 0C-14 -13 -26 -9 -25 1C-26 12 -14 15 0 0Z" fill="#5B74B5" stroke="#3F4E78" stroke-width="2" stroke-linejoin="round" stroke-linecap="round"/>'
        '<path d="M0 0C14 -13 26 -9 25 1C26 12 14 15 0 0Z" fill="#5B74B5" stroke="#3F4E78" stroke-width="2" stroke-linejoin="round" stroke-linecap="round"/>'
        '<circle cx="0" cy="0" r="5.5" fill="#8299D3" stroke="#3F4E78" stroke-width="2"/></g>',
  };
}
